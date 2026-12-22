// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $GoalsTable extends Goals with TableInfo<$GoalsTable, Goal> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GoalsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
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
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _targetDateMeta = const VerificationMeta(
    'targetDate',
  );
  @override
  late final GeneratedColumn<DateTime> targetDate = GeneratedColumn<DateTime>(
    'target_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<GoalStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(GoalStatus.active.name),
      ).withConverter<GoalStatus>($GoalsTable.$converterstatus);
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
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _archivedAtMeta = const VerificationMeta(
    'archivedAt',
  );
  @override
  late final GeneratedColumn<DateTime> archivedAt = GeneratedColumn<DateTime>(
    'archived_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    description,
    targetDate,
    status,
    createdAt,
    updatedAt,
    completedAt,
    archivedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'goals';
  @override
  VerificationContext validateIntegrity(
    Insertable<Goal> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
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
    if (data.containsKey('target_date')) {
      context.handle(
        _targetDateMeta,
        targetDate.isAcceptableOrUnknown(data['target_date']!, _targetDateMeta),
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
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('archived_at')) {
      context.handle(
        _archivedAtMeta,
        archivedAt.isAcceptableOrUnknown(data['archived_at']!, _archivedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Goal map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Goal(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      targetDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}target_date'],
      ),
      status: $GoalsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      archivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}archived_at'],
      ),
    );
  }

  @override
  $GoalsTable createAlias(String alias) {
    return $GoalsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<GoalStatus, String, String> $converterstatus =
      const EnumNameConverter<GoalStatus>(GoalStatus.values);
}

class Goal extends DataClass implements Insertable<Goal> {
  final String id;
  final String title;
  final String? description;
  final DateTime? targetDate;
  final GoalStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;
  final DateTime? archivedAt;
  const Goal({
    required this.id,
    required this.title,
    this.description,
    this.targetDate,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
    this.archivedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || targetDate != null) {
      map['target_date'] = Variable<DateTime>(targetDate);
    }
    {
      map['status'] = Variable<String>(
        $GoalsTable.$converterstatus.toSql(status),
      );
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    if (!nullToAbsent || archivedAt != null) {
      map['archived_at'] = Variable<DateTime>(archivedAt);
    }
    return map;
  }

  GoalsCompanion toCompanion(bool nullToAbsent) {
    return GoalsCompanion(
      id: Value(id),
      title: Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      targetDate: targetDate == null && nullToAbsent
          ? const Value.absent()
          : Value(targetDate),
      status: Value(status),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      archivedAt: archivedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(archivedAt),
    );
  }

  factory Goal.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Goal(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      targetDate: serializer.fromJson<DateTime?>(json['targetDate']),
      status: $GoalsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      archivedAt: serializer.fromJson<DateTime?>(json['archivedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'targetDate': serializer.toJson<DateTime?>(targetDate),
      'status': serializer.toJson<String>(
        $GoalsTable.$converterstatus.toJson(status),
      ),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'archivedAt': serializer.toJson<DateTime?>(archivedAt),
    };
  }

  Goal copyWith({
    String? id,
    String? title,
    Value<String?> description = const Value.absent(),
    Value<DateTime?> targetDate = const Value.absent(),
    GoalStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> completedAt = const Value.absent(),
    Value<DateTime?> archivedAt = const Value.absent(),
  }) => Goal(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description.present ? description.value : this.description,
    targetDate: targetDate.present ? targetDate.value : this.targetDate,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    archivedAt: archivedAt.present ? archivedAt.value : this.archivedAt,
  );
  Goal copyWithCompanion(GoalsCompanion data) {
    return Goal(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      targetDate: data.targetDate.present
          ? data.targetDate.value
          : this.targetDate,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      archivedAt: data.archivedAt.present
          ? data.archivedAt.value
          : this.archivedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Goal(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('targetDate: $targetDate, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('archivedAt: $archivedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    description,
    targetDate,
    status,
    createdAt,
    updatedAt,
    completedAt,
    archivedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Goal &&
          other.id == this.id &&
          other.title == this.title &&
          other.description == this.description &&
          other.targetDate == this.targetDate &&
          other.status == this.status &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.completedAt == this.completedAt &&
          other.archivedAt == this.archivedAt);
}

class GoalsCompanion extends UpdateCompanion<Goal> {
  final Value<String> id;
  final Value<String> title;
  final Value<String?> description;
  final Value<DateTime?> targetDate;
  final Value<GoalStatus> status;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> completedAt;
  final Value<DateTime?> archivedAt;
  final Value<int> rowid;
  const GoalsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.targetDate = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.archivedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GoalsCompanion.insert({
    required String id,
    required String title,
    this.description = const Value.absent(),
    this.targetDate = const Value.absent(),
    this.status = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.completedAt = const Value.absent(),
    this.archivedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Goal> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? description,
    Expression<DateTime>? targetDate,
    Expression<String>? status,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? completedAt,
    Expression<DateTime>? archivedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (targetDate != null) 'target_date': targetDate,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (archivedAt != null) 'archived_at': archivedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GoalsCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String?>? description,
    Value<DateTime?>? targetDate,
    Value<GoalStatus>? status,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? completedAt,
    Value<DateTime?>? archivedAt,
    Value<int>? rowid,
  }) {
    return GoalsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      targetDate: targetDate ?? this.targetDate,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt ?? this.completedAt,
      archivedAt: archivedAt ?? this.archivedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (targetDate.present) {
      map['target_date'] = Variable<DateTime>(targetDate.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $GoalsTable.$converterstatus.toSql(status.value),
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (archivedAt.present) {
      map['archived_at'] = Variable<DateTime>(archivedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GoalsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('targetDate: $targetDate, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TasksTable extends Tasks with TableInfo<$TasksTable, Task> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TasksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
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
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  @override
  late final GeneratedColumnWithTypeConverter<TaskStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(TaskStatus.pending.name),
      ).withConverter<TaskStatus>($TasksTable.$converterstatus);
  @override
  late final GeneratedColumnWithTypeConverter<TaskPriority, String> priority =
      GeneratedColumn<String>(
        'priority',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(TaskPriority.medium.name),
      ).withConverter<TaskPriority>($TasksTable.$converterpriority);
  static const VerificationMeta _dueDateMeta = const VerificationMeta(
    'dueDate',
  );
  @override
  late final GeneratedColumn<DateTime> dueDate = GeneratedColumn<DateTime>(
    'due_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _plannedDateMeta = const VerificationMeta(
    'plannedDate',
  );
  @override
  late final GeneratedColumn<DateTime> plannedDate = GeneratedColumn<DateTime>(
    'planned_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _goalIdMeta = const VerificationMeta('goalId');
  @override
  late final GeneratedColumn<String> goalId = GeneratedColumn<String>(
    'goal_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES goals (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _archivedAtMeta = const VerificationMeta(
    'archivedAt',
  );
  @override
  late final GeneratedColumn<DateTime> archivedAt = GeneratedColumn<DateTime>(
    'archived_at',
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
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    description,
    status,
    priority,
    dueDate,
    plannedDate,
    goalId,
    deletedAt,
    archivedAt,
    createdAt,
    updatedAt,
    completedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tasks';
  @override
  VerificationContext validateIntegrity(
    Insertable<Task> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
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
    if (data.containsKey('due_date')) {
      context.handle(
        _dueDateMeta,
        dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta),
      );
    }
    if (data.containsKey('planned_date')) {
      context.handle(
        _plannedDateMeta,
        plannedDate.isAcceptableOrUnknown(
          data['planned_date']!,
          _plannedDateMeta,
        ),
      );
    }
    if (data.containsKey('goal_id')) {
      context.handle(
        _goalIdMeta,
        goalId.isAcceptableOrUnknown(data['goal_id']!, _goalIdMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('archived_at')) {
      context.handle(
        _archivedAtMeta,
        archivedAt.isAcceptableOrUnknown(data['archived_at']!, _archivedAtMeta),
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
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Task map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Task(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      status: $TasksTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      priority: $TasksTable.$converterpriority.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}priority'],
        )!,
      ),
      dueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_date'],
      ),
      plannedDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}planned_date'],
      ),
      goalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}goal_id'],
      ),
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      archivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}archived_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
    );
  }

  @override
  $TasksTable createAlias(String alias) {
    return $TasksTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<TaskStatus, String, String> $converterstatus =
      const EnumNameConverter<TaskStatus>(TaskStatus.values);
  static JsonTypeConverter2<TaskPriority, String, String> $converterpriority =
      const EnumNameConverter<TaskPriority>(TaskPriority.values);
}

class Task extends DataClass implements Insertable<Task> {
  /// Locally generated stable identifier (UUID v4).
  final String id;

  /// Required, non-empty task title.
  final String title;

  /// Optional free-form description.
  final String? description;

  /// Lifecycle state of the task.
  final TaskStatus status;

  /// Relative importance of the task.
  final TaskPriority priority;

  /// Optional local deadline for the task.
  final DateTime? dueDate;

  /// Optional date on which the user intends to work on the task.
  final DateTime? plannedDate;

  /// Optional Goal giving this task longer-term context.
  final String? goalId;

  /// When the task was soft-deleted, if ever.
  final DateTime? deletedAt;

  /// When the completed task was archived, if ever.
  final DateTime? archivedAt;

  /// When the task was first created.
  final DateTime createdAt;

  /// When the task was last modified.
  final DateTime updatedAt;

  /// When the task was marked as completed, if ever.
  final DateTime? completedAt;
  const Task({
    required this.id,
    required this.title,
    this.description,
    required this.status,
    required this.priority,
    this.dueDate,
    this.plannedDate,
    this.goalId,
    this.deletedAt,
    this.archivedAt,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    {
      map['status'] = Variable<String>(
        $TasksTable.$converterstatus.toSql(status),
      );
    }
    {
      map['priority'] = Variable<String>(
        $TasksTable.$converterpriority.toSql(priority),
      );
    }
    if (!nullToAbsent || dueDate != null) {
      map['due_date'] = Variable<DateTime>(dueDate);
    }
    if (!nullToAbsent || plannedDate != null) {
      map['planned_date'] = Variable<DateTime>(plannedDate);
    }
    if (!nullToAbsent || goalId != null) {
      map['goal_id'] = Variable<String>(goalId);
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    if (!nullToAbsent || archivedAt != null) {
      map['archived_at'] = Variable<DateTime>(archivedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    return map;
  }

  TasksCompanion toCompanion(bool nullToAbsent) {
    return TasksCompanion(
      id: Value(id),
      title: Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      status: Value(status),
      priority: Value(priority),
      dueDate: dueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDate),
      plannedDate: plannedDate == null && nullToAbsent
          ? const Value.absent()
          : Value(plannedDate),
      goalId: goalId == null && nullToAbsent
          ? const Value.absent()
          : Value(goalId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      archivedAt: archivedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(archivedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
    );
  }

  factory Task.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Task(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      status: $TasksTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      priority: $TasksTable.$converterpriority.fromJson(
        serializer.fromJson<String>(json['priority']),
      ),
      dueDate: serializer.fromJson<DateTime?>(json['dueDate']),
      plannedDate: serializer.fromJson<DateTime?>(json['plannedDate']),
      goalId: serializer.fromJson<String?>(json['goalId']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      archivedAt: serializer.fromJson<DateTime?>(json['archivedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'status': serializer.toJson<String>(
        $TasksTable.$converterstatus.toJson(status),
      ),
      'priority': serializer.toJson<String>(
        $TasksTable.$converterpriority.toJson(priority),
      ),
      'dueDate': serializer.toJson<DateTime?>(dueDate),
      'plannedDate': serializer.toJson<DateTime?>(plannedDate),
      'goalId': serializer.toJson<String?>(goalId),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'archivedAt': serializer.toJson<DateTime?>(archivedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
    };
  }

  Task copyWith({
    String? id,
    String? title,
    Value<String?> description = const Value.absent(),
    TaskStatus? status,
    TaskPriority? priority,
    Value<DateTime?> dueDate = const Value.absent(),
    Value<DateTime?> plannedDate = const Value.absent(),
    Value<String?> goalId = const Value.absent(),
    Value<DateTime?> deletedAt = const Value.absent(),
    Value<DateTime?> archivedAt = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> completedAt = const Value.absent(),
  }) => Task(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description.present ? description.value : this.description,
    status: status ?? this.status,
    priority: priority ?? this.priority,
    dueDate: dueDate.present ? dueDate.value : this.dueDate,
    plannedDate: plannedDate.present ? plannedDate.value : this.plannedDate,
    goalId: goalId.present ? goalId.value : this.goalId,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    archivedAt: archivedAt.present ? archivedAt.value : this.archivedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
  );
  Task copyWithCompanion(TasksCompanion data) {
    return Task(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      status: data.status.present ? data.status.value : this.status,
      priority: data.priority.present ? data.priority.value : this.priority,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      plannedDate: data.plannedDate.present
          ? data.plannedDate.value
          : this.plannedDate,
      goalId: data.goalId.present ? data.goalId.value : this.goalId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      archivedAt: data.archivedAt.present
          ? data.archivedAt.value
          : this.archivedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Task(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('status: $status, ')
          ..write('priority: $priority, ')
          ..write('dueDate: $dueDate, ')
          ..write('plannedDate: $plannedDate, ')
          ..write('goalId: $goalId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('completedAt: $completedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    description,
    status,
    priority,
    dueDate,
    plannedDate,
    goalId,
    deletedAt,
    archivedAt,
    createdAt,
    updatedAt,
    completedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Task &&
          other.id == this.id &&
          other.title == this.title &&
          other.description == this.description &&
          other.status == this.status &&
          other.priority == this.priority &&
          other.dueDate == this.dueDate &&
          other.plannedDate == this.plannedDate &&
          other.goalId == this.goalId &&
          other.deletedAt == this.deletedAt &&
          other.archivedAt == this.archivedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.completedAt == this.completedAt);
}

class TasksCompanion extends UpdateCompanion<Task> {
  final Value<String> id;
  final Value<String> title;
  final Value<String?> description;
  final Value<TaskStatus> status;
  final Value<TaskPriority> priority;
  final Value<DateTime?> dueDate;
  final Value<DateTime?> plannedDate;
  final Value<String?> goalId;
  final Value<DateTime?> deletedAt;
  final Value<DateTime?> archivedAt;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> completedAt;
  final Value<int> rowid;
  const TasksCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.status = const Value.absent(),
    this.priority = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.plannedDate = const Value.absent(),
    this.goalId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.archivedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TasksCompanion.insert({
    required String id,
    required String title,
    this.description = const Value.absent(),
    this.status = const Value.absent(),
    this.priority = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.plannedDate = const Value.absent(),
    this.goalId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.archivedAt = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.completedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Task> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? description,
    Expression<String>? status,
    Expression<String>? priority,
    Expression<DateTime>? dueDate,
    Expression<DateTime>? plannedDate,
    Expression<String>? goalId,
    Expression<DateTime>? deletedAt,
    Expression<DateTime>? archivedAt,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? completedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (status != null) 'status': status,
      if (priority != null) 'priority': priority,
      if (dueDate != null) 'due_date': dueDate,
      if (plannedDate != null) 'planned_date': plannedDate,
      if (goalId != null) 'goal_id': goalId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (archivedAt != null) 'archived_at': archivedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TasksCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String?>? description,
    Value<TaskStatus>? status,
    Value<TaskPriority>? priority,
    Value<DateTime?>? dueDate,
    Value<DateTime?>? plannedDate,
    Value<String?>? goalId,
    Value<DateTime?>? deletedAt,
    Value<DateTime?>? archivedAt,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? completedAt,
    Value<int>? rowid,
  }) {
    return TasksCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      dueDate: dueDate ?? this.dueDate,
      plannedDate: plannedDate ?? this.plannedDate,
      goalId: goalId ?? this.goalId,
      deletedAt: deletedAt ?? this.deletedAt,
      archivedAt: archivedAt ?? this.archivedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt ?? this.completedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $TasksTable.$converterstatus.toSql(status.value),
      );
    }
    if (priority.present) {
      map['priority'] = Variable<String>(
        $TasksTable.$converterpriority.toSql(priority.value),
      );
    }
    if (dueDate.present) {
      map['due_date'] = Variable<DateTime>(dueDate.value);
    }
    if (plannedDate.present) {
      map['planned_date'] = Variable<DateTime>(plannedDate.value);
    }
    if (goalId.present) {
      map['goal_id'] = Variable<String>(goalId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (archivedAt.present) {
      map['archived_at'] = Variable<DateTime>(archivedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TasksCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('status: $status, ')
          ..write('priority: $priority, ')
          ..write('dueDate: $dueDate, ')
          ..write('plannedDate: $plannedDate, ')
          ..write('goalId: $goalId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GoalHistoryEventsTable extends GoalHistoryEvents
    with TableInfo<$GoalHistoryEventsTable, GoalHistoryEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GoalHistoryEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _goalIdMeta = const VerificationMeta('goalId');
  @override
  late final GeneratedColumn<String> goalId = GeneratedColumn<String>(
    'goal_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES goals (id) ON DELETE RESTRICT',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<GoalHistoryEventType, String>
  eventType =
      GeneratedColumn<String>(
        'event_type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<GoalHistoryEventType>(
        $GoalHistoryEventsTable.$convertereventType,
      );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _previousStatusMeta = const VerificationMeta(
    'previousStatus',
  );
  @override
  late final GeneratedColumn<String> previousStatus = GeneratedColumn<String>(
    'previous_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _newStatusMeta = const VerificationMeta(
    'newStatus',
  );
  @override
  late final GeneratedColumn<String> newStatus = GeneratedColumn<String>(
    'new_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    goalId,
    eventType,
    occurredAt,
    previousStatus,
    newStatus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'goal_history_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<GoalHistoryEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('goal_id')) {
      context.handle(
        _goalIdMeta,
        goalId.isAcceptableOrUnknown(data['goal_id']!, _goalIdMeta),
      );
    } else if (isInserting) {
      context.missing(_goalIdMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('previous_status')) {
      context.handle(
        _previousStatusMeta,
        previousStatus.isAcceptableOrUnknown(
          data['previous_status']!,
          _previousStatusMeta,
        ),
      );
    }
    if (data.containsKey('new_status')) {
      context.handle(
        _newStatusMeta,
        newStatus.isAcceptableOrUnknown(data['new_status']!, _newStatusMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GoalHistoryEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GoalHistoryEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      goalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}goal_id'],
      )!,
      eventType: $GoalHistoryEventsTable.$convertereventType.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}event_type'],
        )!,
      ),
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at'],
      )!,
      previousStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}previous_status'],
      ),
      newStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}new_status'],
      ),
    );
  }

  @override
  $GoalHistoryEventsTable createAlias(String alias) {
    return $GoalHistoryEventsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<GoalHistoryEventType, String, String>
  $convertereventType = const EnumNameConverter<GoalHistoryEventType>(
    GoalHistoryEventType.values,
  );
}

class GoalHistoryEvent extends DataClass
    implements Insertable<GoalHistoryEvent> {
  final String id;
  final String goalId;
  final GoalHistoryEventType eventType;
  final DateTime occurredAt;
  final String? previousStatus;
  final String? newStatus;
  const GoalHistoryEvent({
    required this.id,
    required this.goalId,
    required this.eventType,
    required this.occurredAt,
    this.previousStatus,
    this.newStatus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['goal_id'] = Variable<String>(goalId);
    {
      map['event_type'] = Variable<String>(
        $GoalHistoryEventsTable.$convertereventType.toSql(eventType),
      );
    }
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    if (!nullToAbsent || previousStatus != null) {
      map['previous_status'] = Variable<String>(previousStatus);
    }
    if (!nullToAbsent || newStatus != null) {
      map['new_status'] = Variable<String>(newStatus);
    }
    return map;
  }

  GoalHistoryEventsCompanion toCompanion(bool nullToAbsent) {
    return GoalHistoryEventsCompanion(
      id: Value(id),
      goalId: Value(goalId),
      eventType: Value(eventType),
      occurredAt: Value(occurredAt),
      previousStatus: previousStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(previousStatus),
      newStatus: newStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(newStatus),
    );
  }

  factory GoalHistoryEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GoalHistoryEvent(
      id: serializer.fromJson<String>(json['id']),
      goalId: serializer.fromJson<String>(json['goalId']),
      eventType: $GoalHistoryEventsTable.$convertereventType.fromJson(
        serializer.fromJson<String>(json['eventType']),
      ),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      previousStatus: serializer.fromJson<String?>(json['previousStatus']),
      newStatus: serializer.fromJson<String?>(json['newStatus']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'goalId': serializer.toJson<String>(goalId),
      'eventType': serializer.toJson<String>(
        $GoalHistoryEventsTable.$convertereventType.toJson(eventType),
      ),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'previousStatus': serializer.toJson<String?>(previousStatus),
      'newStatus': serializer.toJson<String?>(newStatus),
    };
  }

  GoalHistoryEvent copyWith({
    String? id,
    String? goalId,
    GoalHistoryEventType? eventType,
    DateTime? occurredAt,
    Value<String?> previousStatus = const Value.absent(),
    Value<String?> newStatus = const Value.absent(),
  }) => GoalHistoryEvent(
    id: id ?? this.id,
    goalId: goalId ?? this.goalId,
    eventType: eventType ?? this.eventType,
    occurredAt: occurredAt ?? this.occurredAt,
    previousStatus: previousStatus.present
        ? previousStatus.value
        : this.previousStatus,
    newStatus: newStatus.present ? newStatus.value : this.newStatus,
  );
  GoalHistoryEvent copyWithCompanion(GoalHistoryEventsCompanion data) {
    return GoalHistoryEvent(
      id: data.id.present ? data.id.value : this.id,
      goalId: data.goalId.present ? data.goalId.value : this.goalId,
      eventType: data.eventType.present ? data.eventType.value : this.eventType,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      previousStatus: data.previousStatus.present
          ? data.previousStatus.value
          : this.previousStatus,
      newStatus: data.newStatus.present ? data.newStatus.value : this.newStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GoalHistoryEvent(')
          ..write('id: $id, ')
          ..write('goalId: $goalId, ')
          ..write('eventType: $eventType, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('previousStatus: $previousStatus, ')
          ..write('newStatus: $newStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, goalId, eventType, occurredAt, previousStatus, newStatus);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GoalHistoryEvent &&
          other.id == this.id &&
          other.goalId == this.goalId &&
          other.eventType == this.eventType &&
          other.occurredAt == this.occurredAt &&
          other.previousStatus == this.previousStatus &&
          other.newStatus == this.newStatus);
}

class GoalHistoryEventsCompanion extends UpdateCompanion<GoalHistoryEvent> {
  final Value<String> id;
  final Value<String> goalId;
  final Value<GoalHistoryEventType> eventType;
  final Value<DateTime> occurredAt;
  final Value<String?> previousStatus;
  final Value<String?> newStatus;
  final Value<int> rowid;
  const GoalHistoryEventsCompanion({
    this.id = const Value.absent(),
    this.goalId = const Value.absent(),
    this.eventType = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.previousStatus = const Value.absent(),
    this.newStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GoalHistoryEventsCompanion.insert({
    required String id,
    required String goalId,
    required GoalHistoryEventType eventType,
    required DateTime occurredAt,
    this.previousStatus = const Value.absent(),
    this.newStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       goalId = Value(goalId),
       eventType = Value(eventType),
       occurredAt = Value(occurredAt);
  static Insertable<GoalHistoryEvent> custom({
    Expression<String>? id,
    Expression<String>? goalId,
    Expression<String>? eventType,
    Expression<DateTime>? occurredAt,
    Expression<String>? previousStatus,
    Expression<String>? newStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (goalId != null) 'goal_id': goalId,
      if (eventType != null) 'event_type': eventType,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (previousStatus != null) 'previous_status': previousStatus,
      if (newStatus != null) 'new_status': newStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GoalHistoryEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? goalId,
    Value<GoalHistoryEventType>? eventType,
    Value<DateTime>? occurredAt,
    Value<String?>? previousStatus,
    Value<String?>? newStatus,
    Value<int>? rowid,
  }) {
    return GoalHistoryEventsCompanion(
      id: id ?? this.id,
      goalId: goalId ?? this.goalId,
      eventType: eventType ?? this.eventType,
      occurredAt: occurredAt ?? this.occurredAt,
      previousStatus: previousStatus ?? this.previousStatus,
      newStatus: newStatus ?? this.newStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (goalId.present) {
      map['goal_id'] = Variable<String>(goalId.value);
    }
    if (eventType.present) {
      map['event_type'] = Variable<String>(
        $GoalHistoryEventsTable.$convertereventType.toSql(eventType.value),
      );
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (previousStatus.present) {
      map['previous_status'] = Variable<String>(previousStatus.value);
    }
    if (newStatus.present) {
      map['new_status'] = Variable<String>(newStatus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GoalHistoryEventsCompanion(')
          ..write('id: $id, ')
          ..write('goalId: $goalId, ')
          ..write('eventType: $eventType, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('previousStatus: $previousStatus, ')
          ..write('newStatus: $newStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TaskHistoryEventsTable extends TaskHistoryEvents
    with TableInfo<$TaskHistoryEventsTable, TaskHistoryEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TaskHistoryEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<TaskHistoryEventType, String>
  eventType =
      GeneratedColumn<String>(
        'event_type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TaskHistoryEventType>(
        $TaskHistoryEventsTable.$convertereventType,
      );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _previousPlannedDateMeta =
      const VerificationMeta('previousPlannedDate');
  @override
  late final GeneratedColumn<DateTime> previousPlannedDate =
      GeneratedColumn<DateTime>(
        'previous_planned_date',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _newPlannedDateMeta = const VerificationMeta(
    'newPlannedDate',
  );
  @override
  late final GeneratedColumn<DateTime> newPlannedDate =
      GeneratedColumn<DateTime>(
        'new_planned_date',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _previousDueDateMeta = const VerificationMeta(
    'previousDueDate',
  );
  @override
  late final GeneratedColumn<DateTime> previousDueDate =
      GeneratedColumn<DateTime>(
        'previous_due_date',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _newDueDateMeta = const VerificationMeta(
    'newDueDate',
  );
  @override
  late final GeneratedColumn<DateTime> newDueDate = GeneratedColumn<DateTime>(
    'new_due_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _previousStatusMeta = const VerificationMeta(
    'previousStatus',
  );
  @override
  late final GeneratedColumn<String> previousStatus = GeneratedColumn<String>(
    'previous_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _newStatusMeta = const VerificationMeta(
    'newStatus',
  );
  @override
  late final GeneratedColumn<String> newStatus = GeneratedColumn<String>(
    'new_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _previousGoalIdMeta = const VerificationMeta(
    'previousGoalId',
  );
  @override
  late final GeneratedColumn<String> previousGoalId = GeneratedColumn<String>(
    'previous_goal_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _newGoalIdMeta = const VerificationMeta(
    'newGoalId',
  );
  @override
  late final GeneratedColumn<String> newGoalId = GeneratedColumn<String>(
    'new_goal_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    taskId,
    eventType,
    occurredAt,
    previousPlannedDate,
    newPlannedDate,
    previousDueDate,
    newDueDate,
    previousStatus,
    newStatus,
    previousGoalId,
    newGoalId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'task_history_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<TaskHistoryEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('previous_planned_date')) {
      context.handle(
        _previousPlannedDateMeta,
        previousPlannedDate.isAcceptableOrUnknown(
          data['previous_planned_date']!,
          _previousPlannedDateMeta,
        ),
      );
    }
    if (data.containsKey('new_planned_date')) {
      context.handle(
        _newPlannedDateMeta,
        newPlannedDate.isAcceptableOrUnknown(
          data['new_planned_date']!,
          _newPlannedDateMeta,
        ),
      );
    }
    if (data.containsKey('previous_due_date')) {
      context.handle(
        _previousDueDateMeta,
        previousDueDate.isAcceptableOrUnknown(
          data['previous_due_date']!,
          _previousDueDateMeta,
        ),
      );
    }
    if (data.containsKey('new_due_date')) {
      context.handle(
        _newDueDateMeta,
        newDueDate.isAcceptableOrUnknown(
          data['new_due_date']!,
          _newDueDateMeta,
        ),
      );
    }
    if (data.containsKey('previous_status')) {
      context.handle(
        _previousStatusMeta,
        previousStatus.isAcceptableOrUnknown(
          data['previous_status']!,
          _previousStatusMeta,
        ),
      );
    }
    if (data.containsKey('new_status')) {
      context.handle(
        _newStatusMeta,
        newStatus.isAcceptableOrUnknown(data['new_status']!, _newStatusMeta),
      );
    }
    if (data.containsKey('previous_goal_id')) {
      context.handle(
        _previousGoalIdMeta,
        previousGoalId.isAcceptableOrUnknown(
          data['previous_goal_id']!,
          _previousGoalIdMeta,
        ),
      );
    }
    if (data.containsKey('new_goal_id')) {
      context.handle(
        _newGoalIdMeta,
        newGoalId.isAcceptableOrUnknown(data['new_goal_id']!, _newGoalIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TaskHistoryEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TaskHistoryEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      )!,
      eventType: $TaskHistoryEventsTable.$convertereventType.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}event_type'],
        )!,
      ),
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at'],
      )!,
      previousPlannedDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}previous_planned_date'],
      ),
      newPlannedDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}new_planned_date'],
      ),
      previousDueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}previous_due_date'],
      ),
      newDueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}new_due_date'],
      ),
      previousStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}previous_status'],
      ),
      newStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}new_status'],
      ),
      previousGoalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}previous_goal_id'],
      ),
      newGoalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}new_goal_id'],
      ),
    );
  }

  @override
  $TaskHistoryEventsTable createAlias(String alias) {
    return $TaskHistoryEventsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<TaskHistoryEventType, String, String>
  $convertereventType = const EnumNameConverter<TaskHistoryEventType>(
    TaskHistoryEventType.values,
  );
}

class TaskHistoryEvent extends DataClass
    implements Insertable<TaskHistoryEvent> {
  final String id;
  final String taskId;
  final TaskHistoryEventType eventType;
  final DateTime occurredAt;
  final DateTime? previousPlannedDate;
  final DateTime? newPlannedDate;
  final DateTime? previousDueDate;
  final DateTime? newDueDate;
  final String? previousStatus;
  final String? newStatus;
  final String? previousGoalId;
  final String? newGoalId;
  const TaskHistoryEvent({
    required this.id,
    required this.taskId,
    required this.eventType,
    required this.occurredAt,
    this.previousPlannedDate,
    this.newPlannedDate,
    this.previousDueDate,
    this.newDueDate,
    this.previousStatus,
    this.newStatus,
    this.previousGoalId,
    this.newGoalId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['task_id'] = Variable<String>(taskId);
    {
      map['event_type'] = Variable<String>(
        $TaskHistoryEventsTable.$convertereventType.toSql(eventType),
      );
    }
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    if (!nullToAbsent || previousPlannedDate != null) {
      map['previous_planned_date'] = Variable<DateTime>(previousPlannedDate);
    }
    if (!nullToAbsent || newPlannedDate != null) {
      map['new_planned_date'] = Variable<DateTime>(newPlannedDate);
    }
    if (!nullToAbsent || previousDueDate != null) {
      map['previous_due_date'] = Variable<DateTime>(previousDueDate);
    }
    if (!nullToAbsent || newDueDate != null) {
      map['new_due_date'] = Variable<DateTime>(newDueDate);
    }
    if (!nullToAbsent || previousStatus != null) {
      map['previous_status'] = Variable<String>(previousStatus);
    }
    if (!nullToAbsent || newStatus != null) {
      map['new_status'] = Variable<String>(newStatus);
    }
    if (!nullToAbsent || previousGoalId != null) {
      map['previous_goal_id'] = Variable<String>(previousGoalId);
    }
    if (!nullToAbsent || newGoalId != null) {
      map['new_goal_id'] = Variable<String>(newGoalId);
    }
    return map;
  }

  TaskHistoryEventsCompanion toCompanion(bool nullToAbsent) {
    return TaskHistoryEventsCompanion(
      id: Value(id),
      taskId: Value(taskId),
      eventType: Value(eventType),
      occurredAt: Value(occurredAt),
      previousPlannedDate: previousPlannedDate == null && nullToAbsent
          ? const Value.absent()
          : Value(previousPlannedDate),
      newPlannedDate: newPlannedDate == null && nullToAbsent
          ? const Value.absent()
          : Value(newPlannedDate),
      previousDueDate: previousDueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(previousDueDate),
      newDueDate: newDueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(newDueDate),
      previousStatus: previousStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(previousStatus),
      newStatus: newStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(newStatus),
      previousGoalId: previousGoalId == null && nullToAbsent
          ? const Value.absent()
          : Value(previousGoalId),
      newGoalId: newGoalId == null && nullToAbsent
          ? const Value.absent()
          : Value(newGoalId),
    );
  }

  factory TaskHistoryEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TaskHistoryEvent(
      id: serializer.fromJson<String>(json['id']),
      taskId: serializer.fromJson<String>(json['taskId']),
      eventType: $TaskHistoryEventsTable.$convertereventType.fromJson(
        serializer.fromJson<String>(json['eventType']),
      ),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      previousPlannedDate: serializer.fromJson<DateTime?>(
        json['previousPlannedDate'],
      ),
      newPlannedDate: serializer.fromJson<DateTime?>(json['newPlannedDate']),
      previousDueDate: serializer.fromJson<DateTime?>(json['previousDueDate']),
      newDueDate: serializer.fromJson<DateTime?>(json['newDueDate']),
      previousStatus: serializer.fromJson<String?>(json['previousStatus']),
      newStatus: serializer.fromJson<String?>(json['newStatus']),
      previousGoalId: serializer.fromJson<String?>(json['previousGoalId']),
      newGoalId: serializer.fromJson<String?>(json['newGoalId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'taskId': serializer.toJson<String>(taskId),
      'eventType': serializer.toJson<String>(
        $TaskHistoryEventsTable.$convertereventType.toJson(eventType),
      ),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'previousPlannedDate': serializer.toJson<DateTime?>(previousPlannedDate),
      'newPlannedDate': serializer.toJson<DateTime?>(newPlannedDate),
      'previousDueDate': serializer.toJson<DateTime?>(previousDueDate),
      'newDueDate': serializer.toJson<DateTime?>(newDueDate),
      'previousStatus': serializer.toJson<String?>(previousStatus),
      'newStatus': serializer.toJson<String?>(newStatus),
      'previousGoalId': serializer.toJson<String?>(previousGoalId),
      'newGoalId': serializer.toJson<String?>(newGoalId),
    };
  }

  TaskHistoryEvent copyWith({
    String? id,
    String? taskId,
    TaskHistoryEventType? eventType,
    DateTime? occurredAt,
    Value<DateTime?> previousPlannedDate = const Value.absent(),
    Value<DateTime?> newPlannedDate = const Value.absent(),
    Value<DateTime?> previousDueDate = const Value.absent(),
    Value<DateTime?> newDueDate = const Value.absent(),
    Value<String?> previousStatus = const Value.absent(),
    Value<String?> newStatus = const Value.absent(),
    Value<String?> previousGoalId = const Value.absent(),
    Value<String?> newGoalId = const Value.absent(),
  }) => TaskHistoryEvent(
    id: id ?? this.id,
    taskId: taskId ?? this.taskId,
    eventType: eventType ?? this.eventType,
    occurredAt: occurredAt ?? this.occurredAt,
    previousPlannedDate: previousPlannedDate.present
        ? previousPlannedDate.value
        : this.previousPlannedDate,
    newPlannedDate: newPlannedDate.present
        ? newPlannedDate.value
        : this.newPlannedDate,
    previousDueDate: previousDueDate.present
        ? previousDueDate.value
        : this.previousDueDate,
    newDueDate: newDueDate.present ? newDueDate.value : this.newDueDate,
    previousStatus: previousStatus.present
        ? previousStatus.value
        : this.previousStatus,
    newStatus: newStatus.present ? newStatus.value : this.newStatus,
    previousGoalId: previousGoalId.present
        ? previousGoalId.value
        : this.previousGoalId,
    newGoalId: newGoalId.present ? newGoalId.value : this.newGoalId,
  );
  TaskHistoryEvent copyWithCompanion(TaskHistoryEventsCompanion data) {
    return TaskHistoryEvent(
      id: data.id.present ? data.id.value : this.id,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      eventType: data.eventType.present ? data.eventType.value : this.eventType,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      previousPlannedDate: data.previousPlannedDate.present
          ? data.previousPlannedDate.value
          : this.previousPlannedDate,
      newPlannedDate: data.newPlannedDate.present
          ? data.newPlannedDate.value
          : this.newPlannedDate,
      previousDueDate: data.previousDueDate.present
          ? data.previousDueDate.value
          : this.previousDueDate,
      newDueDate: data.newDueDate.present
          ? data.newDueDate.value
          : this.newDueDate,
      previousStatus: data.previousStatus.present
          ? data.previousStatus.value
          : this.previousStatus,
      newStatus: data.newStatus.present ? data.newStatus.value : this.newStatus,
      previousGoalId: data.previousGoalId.present
          ? data.previousGoalId.value
          : this.previousGoalId,
      newGoalId: data.newGoalId.present ? data.newGoalId.value : this.newGoalId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TaskHistoryEvent(')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('eventType: $eventType, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('previousPlannedDate: $previousPlannedDate, ')
          ..write('newPlannedDate: $newPlannedDate, ')
          ..write('previousDueDate: $previousDueDate, ')
          ..write('newDueDate: $newDueDate, ')
          ..write('previousStatus: $previousStatus, ')
          ..write('newStatus: $newStatus, ')
          ..write('previousGoalId: $previousGoalId, ')
          ..write('newGoalId: $newGoalId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    taskId,
    eventType,
    occurredAt,
    previousPlannedDate,
    newPlannedDate,
    previousDueDate,
    newDueDate,
    previousStatus,
    newStatus,
    previousGoalId,
    newGoalId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TaskHistoryEvent &&
          other.id == this.id &&
          other.taskId == this.taskId &&
          other.eventType == this.eventType &&
          other.occurredAt == this.occurredAt &&
          other.previousPlannedDate == this.previousPlannedDate &&
          other.newPlannedDate == this.newPlannedDate &&
          other.previousDueDate == this.previousDueDate &&
          other.newDueDate == this.newDueDate &&
          other.previousStatus == this.previousStatus &&
          other.newStatus == this.newStatus &&
          other.previousGoalId == this.previousGoalId &&
          other.newGoalId == this.newGoalId);
}

class TaskHistoryEventsCompanion extends UpdateCompanion<TaskHistoryEvent> {
  final Value<String> id;
  final Value<String> taskId;
  final Value<TaskHistoryEventType> eventType;
  final Value<DateTime> occurredAt;
  final Value<DateTime?> previousPlannedDate;
  final Value<DateTime?> newPlannedDate;
  final Value<DateTime?> previousDueDate;
  final Value<DateTime?> newDueDate;
  final Value<String?> previousStatus;
  final Value<String?> newStatus;
  final Value<String?> previousGoalId;
  final Value<String?> newGoalId;
  final Value<int> rowid;
  const TaskHistoryEventsCompanion({
    this.id = const Value.absent(),
    this.taskId = const Value.absent(),
    this.eventType = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.previousPlannedDate = const Value.absent(),
    this.newPlannedDate = const Value.absent(),
    this.previousDueDate = const Value.absent(),
    this.newDueDate = const Value.absent(),
    this.previousStatus = const Value.absent(),
    this.newStatus = const Value.absent(),
    this.previousGoalId = const Value.absent(),
    this.newGoalId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TaskHistoryEventsCompanion.insert({
    required String id,
    required String taskId,
    required TaskHistoryEventType eventType,
    required DateTime occurredAt,
    this.previousPlannedDate = const Value.absent(),
    this.newPlannedDate = const Value.absent(),
    this.previousDueDate = const Value.absent(),
    this.newDueDate = const Value.absent(),
    this.previousStatus = const Value.absent(),
    this.newStatus = const Value.absent(),
    this.previousGoalId = const Value.absent(),
    this.newGoalId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       taskId = Value(taskId),
       eventType = Value(eventType),
       occurredAt = Value(occurredAt);
  static Insertable<TaskHistoryEvent> custom({
    Expression<String>? id,
    Expression<String>? taskId,
    Expression<String>? eventType,
    Expression<DateTime>? occurredAt,
    Expression<DateTime>? previousPlannedDate,
    Expression<DateTime>? newPlannedDate,
    Expression<DateTime>? previousDueDate,
    Expression<DateTime>? newDueDate,
    Expression<String>? previousStatus,
    Expression<String>? newStatus,
    Expression<String>? previousGoalId,
    Expression<String>? newGoalId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (taskId != null) 'task_id': taskId,
      if (eventType != null) 'event_type': eventType,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (previousPlannedDate != null)
        'previous_planned_date': previousPlannedDate,
      if (newPlannedDate != null) 'new_planned_date': newPlannedDate,
      if (previousDueDate != null) 'previous_due_date': previousDueDate,
      if (newDueDate != null) 'new_due_date': newDueDate,
      if (previousStatus != null) 'previous_status': previousStatus,
      if (newStatus != null) 'new_status': newStatus,
      if (previousGoalId != null) 'previous_goal_id': previousGoalId,
      if (newGoalId != null) 'new_goal_id': newGoalId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TaskHistoryEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? taskId,
    Value<TaskHistoryEventType>? eventType,
    Value<DateTime>? occurredAt,
    Value<DateTime?>? previousPlannedDate,
    Value<DateTime?>? newPlannedDate,
    Value<DateTime?>? previousDueDate,
    Value<DateTime?>? newDueDate,
    Value<String?>? previousStatus,
    Value<String?>? newStatus,
    Value<String?>? previousGoalId,
    Value<String?>? newGoalId,
    Value<int>? rowid,
  }) {
    return TaskHistoryEventsCompanion(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      eventType: eventType ?? this.eventType,
      occurredAt: occurredAt ?? this.occurredAt,
      previousPlannedDate: previousPlannedDate ?? this.previousPlannedDate,
      newPlannedDate: newPlannedDate ?? this.newPlannedDate,
      previousDueDate: previousDueDate ?? this.previousDueDate,
      newDueDate: newDueDate ?? this.newDueDate,
      previousStatus: previousStatus ?? this.previousStatus,
      newStatus: newStatus ?? this.newStatus,
      previousGoalId: previousGoalId ?? this.previousGoalId,
      newGoalId: newGoalId ?? this.newGoalId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (eventType.present) {
      map['event_type'] = Variable<String>(
        $TaskHistoryEventsTable.$convertereventType.toSql(eventType.value),
      );
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (previousPlannedDate.present) {
      map['previous_planned_date'] = Variable<DateTime>(
        previousPlannedDate.value,
      );
    }
    if (newPlannedDate.present) {
      map['new_planned_date'] = Variable<DateTime>(newPlannedDate.value);
    }
    if (previousDueDate.present) {
      map['previous_due_date'] = Variable<DateTime>(previousDueDate.value);
    }
    if (newDueDate.present) {
      map['new_due_date'] = Variable<DateTime>(newDueDate.value);
    }
    if (previousStatus.present) {
      map['previous_status'] = Variable<String>(previousStatus.value);
    }
    if (newStatus.present) {
      map['new_status'] = Variable<String>(newStatus.value);
    }
    if (previousGoalId.present) {
      map['previous_goal_id'] = Variable<String>(previousGoalId.value);
    }
    if (newGoalId.present) {
      map['new_goal_id'] = Variable<String>(newGoalId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TaskHistoryEventsCompanion(')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('eventType: $eventType, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('previousPlannedDate: $previousPlannedDate, ')
          ..write('newPlannedDate: $newPlannedDate, ')
          ..write('previousDueDate: $previousDueDate, ')
          ..write('newDueDate: $newDueDate, ')
          ..write('previousStatus: $previousStatus, ')
          ..write('newStatus: $newStatus, ')
          ..write('previousGoalId: $previousGoalId, ')
          ..write('newGoalId: $newGoalId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReminderPreferencesTable extends ReminderPreferences
    with TableInfo<$ReminderPreferencesTable, ReminderPreference> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReminderPreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remindersEnabledMeta = const VerificationMeta(
    'remindersEnabled',
  );
  @override
  late final GeneratedColumn<bool> remindersEnabled = GeneratedColumn<bool>(
    'reminders_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("reminders_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _quietHoursEnabledMeta = const VerificationMeta(
    'quietHoursEnabled',
  );
  @override
  late final GeneratedColumn<bool> quietHoursEnabled = GeneratedColumn<bool>(
    'quiet_hours_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("quiet_hours_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _quietHoursStartMinuteMeta =
      const VerificationMeta('quietHoursStartMinute');
  @override
  late final GeneratedColumn<int> quietHoursStartMinute = GeneratedColumn<int>(
    'quiet_hours_start_minute',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1380),
  );
  static const VerificationMeta _quietHoursEndMinuteMeta =
      const VerificationMeta('quietHoursEndMinute');
  @override
  late final GeneratedColumn<int> quietHoursEndMinute = GeneratedColumn<int>(
    'quiet_hours_end_minute',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(480),
  );
  static const VerificationMeta _updatedAtUtcMsMeta = const VerificationMeta(
    'updatedAtUtcMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtUtcMs = GeneratedColumn<int>(
    'updated_at_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    remindersEnabled,
    quietHoursEnabled,
    quietHoursStartMinute,
    quietHoursEndMinute,
    updatedAtUtcMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderPreference> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('reminders_enabled')) {
      context.handle(
        _remindersEnabledMeta,
        remindersEnabled.isAcceptableOrUnknown(
          data['reminders_enabled']!,
          _remindersEnabledMeta,
        ),
      );
    }
    if (data.containsKey('quiet_hours_enabled')) {
      context.handle(
        _quietHoursEnabledMeta,
        quietHoursEnabled.isAcceptableOrUnknown(
          data['quiet_hours_enabled']!,
          _quietHoursEnabledMeta,
        ),
      );
    }
    if (data.containsKey('quiet_hours_start_minute')) {
      context.handle(
        _quietHoursStartMinuteMeta,
        quietHoursStartMinute.isAcceptableOrUnknown(
          data['quiet_hours_start_minute']!,
          _quietHoursStartMinuteMeta,
        ),
      );
    }
    if (data.containsKey('quiet_hours_end_minute')) {
      context.handle(
        _quietHoursEndMinuteMeta,
        quietHoursEndMinute.isAcceptableOrUnknown(
          data['quiet_hours_end_minute']!,
          _quietHoursEndMinuteMeta,
        ),
      );
    }
    if (data.containsKey('updated_at_utc_ms')) {
      context.handle(
        _updatedAtUtcMsMeta,
        updatedAtUtcMs.isAcceptableOrUnknown(
          data['updated_at_utc_ms']!,
          _updatedAtUtcMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtUtcMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReminderPreference map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderPreference(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      remindersEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}reminders_enabled'],
      )!,
      quietHoursEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}quiet_hours_enabled'],
      )!,
      quietHoursStartMinute: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quiet_hours_start_minute'],
      )!,
      quietHoursEndMinute: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quiet_hours_end_minute'],
      )!,
      updatedAtUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_utc_ms'],
      )!,
    );
  }

  @override
  $ReminderPreferencesTable createAlias(String alias) {
    return $ReminderPreferencesTable(attachedDatabase, alias);
  }
}

class ReminderPreference extends DataClass
    implements Insertable<ReminderPreference> {
  final String id;
  final bool remindersEnabled;
  final bool quietHoursEnabled;
  final int quietHoursStartMinute;
  final int quietHoursEndMinute;
  final int updatedAtUtcMs;
  const ReminderPreference({
    required this.id,
    required this.remindersEnabled,
    required this.quietHoursEnabled,
    required this.quietHoursStartMinute,
    required this.quietHoursEndMinute,
    required this.updatedAtUtcMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['reminders_enabled'] = Variable<bool>(remindersEnabled);
    map['quiet_hours_enabled'] = Variable<bool>(quietHoursEnabled);
    map['quiet_hours_start_minute'] = Variable<int>(quietHoursStartMinute);
    map['quiet_hours_end_minute'] = Variable<int>(quietHoursEndMinute);
    map['updated_at_utc_ms'] = Variable<int>(updatedAtUtcMs);
    return map;
  }

  ReminderPreferencesCompanion toCompanion(bool nullToAbsent) {
    return ReminderPreferencesCompanion(
      id: Value(id),
      remindersEnabled: Value(remindersEnabled),
      quietHoursEnabled: Value(quietHoursEnabled),
      quietHoursStartMinute: Value(quietHoursStartMinute),
      quietHoursEndMinute: Value(quietHoursEndMinute),
      updatedAtUtcMs: Value(updatedAtUtcMs),
    );
  }

  factory ReminderPreference.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderPreference(
      id: serializer.fromJson<String>(json['id']),
      remindersEnabled: serializer.fromJson<bool>(json['remindersEnabled']),
      quietHoursEnabled: serializer.fromJson<bool>(json['quietHoursEnabled']),
      quietHoursStartMinute: serializer.fromJson<int>(
        json['quietHoursStartMinute'],
      ),
      quietHoursEndMinute: serializer.fromJson<int>(
        json['quietHoursEndMinute'],
      ),
      updatedAtUtcMs: serializer.fromJson<int>(json['updatedAtUtcMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'remindersEnabled': serializer.toJson<bool>(remindersEnabled),
      'quietHoursEnabled': serializer.toJson<bool>(quietHoursEnabled),
      'quietHoursStartMinute': serializer.toJson<int>(quietHoursStartMinute),
      'quietHoursEndMinute': serializer.toJson<int>(quietHoursEndMinute),
      'updatedAtUtcMs': serializer.toJson<int>(updatedAtUtcMs),
    };
  }

  ReminderPreference copyWith({
    String? id,
    bool? remindersEnabled,
    bool? quietHoursEnabled,
    int? quietHoursStartMinute,
    int? quietHoursEndMinute,
    int? updatedAtUtcMs,
  }) => ReminderPreference(
    id: id ?? this.id,
    remindersEnabled: remindersEnabled ?? this.remindersEnabled,
    quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
    quietHoursStartMinute: quietHoursStartMinute ?? this.quietHoursStartMinute,
    quietHoursEndMinute: quietHoursEndMinute ?? this.quietHoursEndMinute,
    updatedAtUtcMs: updatedAtUtcMs ?? this.updatedAtUtcMs,
  );
  ReminderPreference copyWithCompanion(ReminderPreferencesCompanion data) {
    return ReminderPreference(
      id: data.id.present ? data.id.value : this.id,
      remindersEnabled: data.remindersEnabled.present
          ? data.remindersEnabled.value
          : this.remindersEnabled,
      quietHoursEnabled: data.quietHoursEnabled.present
          ? data.quietHoursEnabled.value
          : this.quietHoursEnabled,
      quietHoursStartMinute: data.quietHoursStartMinute.present
          ? data.quietHoursStartMinute.value
          : this.quietHoursStartMinute,
      quietHoursEndMinute: data.quietHoursEndMinute.present
          ? data.quietHoursEndMinute.value
          : this.quietHoursEndMinute,
      updatedAtUtcMs: data.updatedAtUtcMs.present
          ? data.updatedAtUtcMs.value
          : this.updatedAtUtcMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderPreference(')
          ..write('id: $id, ')
          ..write('remindersEnabled: $remindersEnabled, ')
          ..write('quietHoursEnabled: $quietHoursEnabled, ')
          ..write('quietHoursStartMinute: $quietHoursStartMinute, ')
          ..write('quietHoursEndMinute: $quietHoursEndMinute, ')
          ..write('updatedAtUtcMs: $updatedAtUtcMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    remindersEnabled,
    quietHoursEnabled,
    quietHoursStartMinute,
    quietHoursEndMinute,
    updatedAtUtcMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderPreference &&
          other.id == this.id &&
          other.remindersEnabled == this.remindersEnabled &&
          other.quietHoursEnabled == this.quietHoursEnabled &&
          other.quietHoursStartMinute == this.quietHoursStartMinute &&
          other.quietHoursEndMinute == this.quietHoursEndMinute &&
          other.updatedAtUtcMs == this.updatedAtUtcMs);
}

class ReminderPreferencesCompanion extends UpdateCompanion<ReminderPreference> {
  final Value<String> id;
  final Value<bool> remindersEnabled;
  final Value<bool> quietHoursEnabled;
  final Value<int> quietHoursStartMinute;
  final Value<int> quietHoursEndMinute;
  final Value<int> updatedAtUtcMs;
  final Value<int> rowid;
  const ReminderPreferencesCompanion({
    this.id = const Value.absent(),
    this.remindersEnabled = const Value.absent(),
    this.quietHoursEnabled = const Value.absent(),
    this.quietHoursStartMinute = const Value.absent(),
    this.quietHoursEndMinute = const Value.absent(),
    this.updatedAtUtcMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReminderPreferencesCompanion.insert({
    required String id,
    this.remindersEnabled = const Value.absent(),
    this.quietHoursEnabled = const Value.absent(),
    this.quietHoursStartMinute = const Value.absent(),
    this.quietHoursEndMinute = const Value.absent(),
    required int updatedAtUtcMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAtUtcMs = Value(updatedAtUtcMs);
  static Insertable<ReminderPreference> custom({
    Expression<String>? id,
    Expression<bool>? remindersEnabled,
    Expression<bool>? quietHoursEnabled,
    Expression<int>? quietHoursStartMinute,
    Expression<int>? quietHoursEndMinute,
    Expression<int>? updatedAtUtcMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (remindersEnabled != null) 'reminders_enabled': remindersEnabled,
      if (quietHoursEnabled != null) 'quiet_hours_enabled': quietHoursEnabled,
      if (quietHoursStartMinute != null)
        'quiet_hours_start_minute': quietHoursStartMinute,
      if (quietHoursEndMinute != null)
        'quiet_hours_end_minute': quietHoursEndMinute,
      if (updatedAtUtcMs != null) 'updated_at_utc_ms': updatedAtUtcMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReminderPreferencesCompanion copyWith({
    Value<String>? id,
    Value<bool>? remindersEnabled,
    Value<bool>? quietHoursEnabled,
    Value<int>? quietHoursStartMinute,
    Value<int>? quietHoursEndMinute,
    Value<int>? updatedAtUtcMs,
    Value<int>? rowid,
  }) {
    return ReminderPreferencesCompanion(
      id: id ?? this.id,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietHoursStartMinute:
          quietHoursStartMinute ?? this.quietHoursStartMinute,
      quietHoursEndMinute: quietHoursEndMinute ?? this.quietHoursEndMinute,
      updatedAtUtcMs: updatedAtUtcMs ?? this.updatedAtUtcMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (remindersEnabled.present) {
      map['reminders_enabled'] = Variable<bool>(remindersEnabled.value);
    }
    if (quietHoursEnabled.present) {
      map['quiet_hours_enabled'] = Variable<bool>(quietHoursEnabled.value);
    }
    if (quietHoursStartMinute.present) {
      map['quiet_hours_start_minute'] = Variable<int>(
        quietHoursStartMinute.value,
      );
    }
    if (quietHoursEndMinute.present) {
      map['quiet_hours_end_minute'] = Variable<int>(quietHoursEndMinute.value);
    }
    if (updatedAtUtcMs.present) {
      map['updated_at_utc_ms'] = Variable<int>(updatedAtUtcMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderPreferencesCompanion(')
          ..write('id: $id, ')
          ..write('remindersEnabled: $remindersEnabled, ')
          ..write('quietHoursEnabled: $quietHoursEnabled, ')
          ..write('quietHoursStartMinute: $quietHoursStartMinute, ')
          ..write('quietHoursEndMinute: $quietHoursEndMinute, ')
          ..write('updatedAtUtcMs: $updatedAtUtcMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReminderWindowPreferencesTable extends ReminderWindowPreferences
    with TableInfo<$ReminderWindowPreferencesTable, ReminderWindowPreference> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReminderWindowPreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _windowIdMeta = const VerificationMeta(
    'windowId',
  );
  @override
  late final GeneratedColumn<String> windowId = GeneratedColumn<String>(
    'window_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
  );
  static const VerificationMeta _localMinuteOfDayMeta = const VerificationMeta(
    'localMinuteOfDay',
  );
  @override
  late final GeneratedColumn<int> localMinuteOfDay = GeneratedColumn<int>(
    'local_minute_of_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtUtcMsMeta = const VerificationMeta(
    'updatedAtUtcMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtUtcMs = GeneratedColumn<int>(
    'updated_at_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    windowId,
    enabled,
    localMinuteOfDay,
    updatedAtUtcMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_window_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderWindowPreference> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('window_id')) {
      context.handle(
        _windowIdMeta,
        windowId.isAcceptableOrUnknown(data['window_id']!, _windowIdMeta),
      );
    } else if (isInserting) {
      context.missing(_windowIdMeta);
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    } else if (isInserting) {
      context.missing(_enabledMeta);
    }
    if (data.containsKey('local_minute_of_day')) {
      context.handle(
        _localMinuteOfDayMeta,
        localMinuteOfDay.isAcceptableOrUnknown(
          data['local_minute_of_day']!,
          _localMinuteOfDayMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_localMinuteOfDayMeta);
    }
    if (data.containsKey('updated_at_utc_ms')) {
      context.handle(
        _updatedAtUtcMsMeta,
        updatedAtUtcMs.isAcceptableOrUnknown(
          data['updated_at_utc_ms']!,
          _updatedAtUtcMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtUtcMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {windowId};
  @override
  ReminderWindowPreference map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderWindowPreference(
      windowId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}window_id'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      localMinuteOfDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_minute_of_day'],
      )!,
      updatedAtUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_utc_ms'],
      )!,
    );
  }

  @override
  $ReminderWindowPreferencesTable createAlias(String alias) {
    return $ReminderWindowPreferencesTable(attachedDatabase, alias);
  }
}

class ReminderWindowPreference extends DataClass
    implements Insertable<ReminderWindowPreference> {
  final String windowId;
  final bool enabled;
  final int localMinuteOfDay;
  final int updatedAtUtcMs;
  const ReminderWindowPreference({
    required this.windowId,
    required this.enabled,
    required this.localMinuteOfDay,
    required this.updatedAtUtcMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['window_id'] = Variable<String>(windowId);
    map['enabled'] = Variable<bool>(enabled);
    map['local_minute_of_day'] = Variable<int>(localMinuteOfDay);
    map['updated_at_utc_ms'] = Variable<int>(updatedAtUtcMs);
    return map;
  }

  ReminderWindowPreferencesCompanion toCompanion(bool nullToAbsent) {
    return ReminderWindowPreferencesCompanion(
      windowId: Value(windowId),
      enabled: Value(enabled),
      localMinuteOfDay: Value(localMinuteOfDay),
      updatedAtUtcMs: Value(updatedAtUtcMs),
    );
  }

  factory ReminderWindowPreference.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderWindowPreference(
      windowId: serializer.fromJson<String>(json['windowId']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      localMinuteOfDay: serializer.fromJson<int>(json['localMinuteOfDay']),
      updatedAtUtcMs: serializer.fromJson<int>(json['updatedAtUtcMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'windowId': serializer.toJson<String>(windowId),
      'enabled': serializer.toJson<bool>(enabled),
      'localMinuteOfDay': serializer.toJson<int>(localMinuteOfDay),
      'updatedAtUtcMs': serializer.toJson<int>(updatedAtUtcMs),
    };
  }

  ReminderWindowPreference copyWith({
    String? windowId,
    bool? enabled,
    int? localMinuteOfDay,
    int? updatedAtUtcMs,
  }) => ReminderWindowPreference(
    windowId: windowId ?? this.windowId,
    enabled: enabled ?? this.enabled,
    localMinuteOfDay: localMinuteOfDay ?? this.localMinuteOfDay,
    updatedAtUtcMs: updatedAtUtcMs ?? this.updatedAtUtcMs,
  );
  ReminderWindowPreference copyWithCompanion(
    ReminderWindowPreferencesCompanion data,
  ) {
    return ReminderWindowPreference(
      windowId: data.windowId.present ? data.windowId.value : this.windowId,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      localMinuteOfDay: data.localMinuteOfDay.present
          ? data.localMinuteOfDay.value
          : this.localMinuteOfDay,
      updatedAtUtcMs: data.updatedAtUtcMs.present
          ? data.updatedAtUtcMs.value
          : this.updatedAtUtcMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderWindowPreference(')
          ..write('windowId: $windowId, ')
          ..write('enabled: $enabled, ')
          ..write('localMinuteOfDay: $localMinuteOfDay, ')
          ..write('updatedAtUtcMs: $updatedAtUtcMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(windowId, enabled, localMinuteOfDay, updatedAtUtcMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderWindowPreference &&
          other.windowId == this.windowId &&
          other.enabled == this.enabled &&
          other.localMinuteOfDay == this.localMinuteOfDay &&
          other.updatedAtUtcMs == this.updatedAtUtcMs);
}

class ReminderWindowPreferencesCompanion
    extends UpdateCompanion<ReminderWindowPreference> {
  final Value<String> windowId;
  final Value<bool> enabled;
  final Value<int> localMinuteOfDay;
  final Value<int> updatedAtUtcMs;
  final Value<int> rowid;
  const ReminderWindowPreferencesCompanion({
    this.windowId = const Value.absent(),
    this.enabled = const Value.absent(),
    this.localMinuteOfDay = const Value.absent(),
    this.updatedAtUtcMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReminderWindowPreferencesCompanion.insert({
    required String windowId,
    required bool enabled,
    required int localMinuteOfDay,
    required int updatedAtUtcMs,
    this.rowid = const Value.absent(),
  }) : windowId = Value(windowId),
       enabled = Value(enabled),
       localMinuteOfDay = Value(localMinuteOfDay),
       updatedAtUtcMs = Value(updatedAtUtcMs);
  static Insertable<ReminderWindowPreference> custom({
    Expression<String>? windowId,
    Expression<bool>? enabled,
    Expression<int>? localMinuteOfDay,
    Expression<int>? updatedAtUtcMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (windowId != null) 'window_id': windowId,
      if (enabled != null) 'enabled': enabled,
      if (localMinuteOfDay != null) 'local_minute_of_day': localMinuteOfDay,
      if (updatedAtUtcMs != null) 'updated_at_utc_ms': updatedAtUtcMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReminderWindowPreferencesCompanion copyWith({
    Value<String>? windowId,
    Value<bool>? enabled,
    Value<int>? localMinuteOfDay,
    Value<int>? updatedAtUtcMs,
    Value<int>? rowid,
  }) {
    return ReminderWindowPreferencesCompanion(
      windowId: windowId ?? this.windowId,
      enabled: enabled ?? this.enabled,
      localMinuteOfDay: localMinuteOfDay ?? this.localMinuteOfDay,
      updatedAtUtcMs: updatedAtUtcMs ?? this.updatedAtUtcMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (windowId.present) {
      map['window_id'] = Variable<String>(windowId.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (localMinuteOfDay.present) {
      map['local_minute_of_day'] = Variable<int>(localMinuteOfDay.value);
    }
    if (updatedAtUtcMs.present) {
      map['updated_at_utc_ms'] = Variable<int>(updatedAtUtcMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderWindowPreferencesCompanion(')
          ..write('windowId: $windowId, ')
          ..write('enabled: $enabled, ')
          ..write('localMinuteOfDay: $localMinuteOfDay, ')
          ..write('updatedAtUtcMs: $updatedAtUtcMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReminderCheckInRecordsTable extends ReminderCheckInRecords
    with TableInfo<$ReminderCheckInRecordsTable, ReminderCheckInRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReminderCheckInRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _localDateKeyMeta = const VerificationMeta(
    'localDateKey',
  );
  @override
  late final GeneratedColumn<String> localDateKey = GeneratedColumn<String>(
    'local_date_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _windowIdMeta = const VerificationMeta(
    'windowId',
  );
  @override
  late final GeneratedColumn<String> windowId = GeneratedColumn<String>(
    'window_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _windowMinuteOfDayMeta = const VerificationMeta(
    'windowMinuteOfDay',
  );
  @override
  late final GeneratedColumn<int> windowMinuteOfDay = GeneratedColumn<int>(
    'window_minute_of_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _evaluatedAtUtcMsMeta = const VerificationMeta(
    'evaluatedAtUtcMs',
  );
  @override
  late final GeneratedColumn<int> evaluatedAtUtcMs = GeneratedColumn<int>(
    'evaluated_at_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _opportunityExpiryUtcMsMeta =
      const VerificationMeta('opportunityExpiryUtcMs');
  @override
  late final GeneratedColumn<int> opportunityExpiryUtcMs = GeneratedColumn<int>(
    'opportunity_expiry_utc_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _catchUpUntilUtcMsMeta = const VerificationMeta(
    'catchUpUntilUtcMs',
  );
  @override
  late final GeneratedColumn<int> catchUpUntilUtcMs = GeneratedColumn<int>(
    'catch_up_until_utc_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _decisionCodeMeta = const VerificationMeta(
    'decisionCode',
  );
  @override
  late final GeneratedColumn<String> decisionCode = GeneratedColumn<String>(
    'decision_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptCountMeta = const VerificationMeta(
    'attemptCount',
  );
  @override
  late final GeneratedColumn<int> attemptCount = GeneratedColumn<int>(
    'attempt_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastAttemptAtUtcMsMeta =
      const VerificationMeta('lastAttemptAtUtcMs');
  @override
  late final GeneratedColumn<int> lastAttemptAtUtcMs = GeneratedColumn<int>(
    'last_attempt_at_utc_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _platformAcceptedAtUtcMsMeta =
      const VerificationMeta('platformAcceptedAtUtcMs');
  @override
  late final GeneratedColumn<int> platformAcceptedAtUtcMs =
      GeneratedColumn<int>(
        'platform_accepted_at_utc_ms',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastErrorCodeMeta = const VerificationMeta(
    'lastErrorCode',
  );
  @override
  late final GeneratedColumn<String> lastErrorCode = GeneratedColumn<String>(
    'last_error_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    localDateKey,
    windowId,
    windowMinuteOfDay,
    evaluatedAtUtcMs,
    opportunityExpiryUtcMs,
    catchUpUntilUtcMs,
    decisionCode,
    state,
    attemptCount,
    lastAttemptAtUtcMs,
    platformAcceptedAtUtcMs,
    lastErrorCode,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_check_in_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderCheckInRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('local_date_key')) {
      context.handle(
        _localDateKeyMeta,
        localDateKey.isAcceptableOrUnknown(
          data['local_date_key']!,
          _localDateKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_localDateKeyMeta);
    }
    if (data.containsKey('window_id')) {
      context.handle(
        _windowIdMeta,
        windowId.isAcceptableOrUnknown(data['window_id']!, _windowIdMeta),
      );
    } else if (isInserting) {
      context.missing(_windowIdMeta);
    }
    if (data.containsKey('window_minute_of_day')) {
      context.handle(
        _windowMinuteOfDayMeta,
        windowMinuteOfDay.isAcceptableOrUnknown(
          data['window_minute_of_day']!,
          _windowMinuteOfDayMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_windowMinuteOfDayMeta);
    }
    if (data.containsKey('evaluated_at_utc_ms')) {
      context.handle(
        _evaluatedAtUtcMsMeta,
        evaluatedAtUtcMs.isAcceptableOrUnknown(
          data['evaluated_at_utc_ms']!,
          _evaluatedAtUtcMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_evaluatedAtUtcMsMeta);
    }
    if (data.containsKey('opportunity_expiry_utc_ms')) {
      context.handle(
        _opportunityExpiryUtcMsMeta,
        opportunityExpiryUtcMs.isAcceptableOrUnknown(
          data['opportunity_expiry_utc_ms']!,
          _opportunityExpiryUtcMsMeta,
        ),
      );
    }
    if (data.containsKey('catch_up_until_utc_ms')) {
      context.handle(
        _catchUpUntilUtcMsMeta,
        catchUpUntilUtcMs.isAcceptableOrUnknown(
          data['catch_up_until_utc_ms']!,
          _catchUpUntilUtcMsMeta,
        ),
      );
    }
    if (data.containsKey('decision_code')) {
      context.handle(
        _decisionCodeMeta,
        decisionCode.isAcceptableOrUnknown(
          data['decision_code']!,
          _decisionCodeMeta,
        ),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('attempt_count')) {
      context.handle(
        _attemptCountMeta,
        attemptCount.isAcceptableOrUnknown(
          data['attempt_count']!,
          _attemptCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_attemptCountMeta);
    }
    if (data.containsKey('last_attempt_at_utc_ms')) {
      context.handle(
        _lastAttemptAtUtcMsMeta,
        lastAttemptAtUtcMs.isAcceptableOrUnknown(
          data['last_attempt_at_utc_ms']!,
          _lastAttemptAtUtcMsMeta,
        ),
      );
    }
    if (data.containsKey('platform_accepted_at_utc_ms')) {
      context.handle(
        _platformAcceptedAtUtcMsMeta,
        platformAcceptedAtUtcMs.isAcceptableOrUnknown(
          data['platform_accepted_at_utc_ms']!,
          _platformAcceptedAtUtcMsMeta,
        ),
      );
    }
    if (data.containsKey('last_error_code')) {
      context.handle(
        _lastErrorCodeMeta,
        lastErrorCode.isAcceptableOrUnknown(
          data['last_error_code']!,
          _lastErrorCodeMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {localDateKey, windowId};
  @override
  ReminderCheckInRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderCheckInRecord(
      localDateKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_date_key'],
      )!,
      windowId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}window_id'],
      )!,
      windowMinuteOfDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}window_minute_of_day'],
      )!,
      evaluatedAtUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}evaluated_at_utc_ms'],
      )!,
      opportunityExpiryUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opportunity_expiry_utc_ms'],
      ),
      catchUpUntilUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}catch_up_until_utc_ms'],
      ),
      decisionCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}decision_code'],
      ),
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      attemptCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempt_count'],
      )!,
      lastAttemptAtUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_attempt_at_utc_ms'],
      ),
      platformAcceptedAtUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}platform_accepted_at_utc_ms'],
      ),
      lastErrorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error_code'],
      ),
    );
  }

  @override
  $ReminderCheckInRecordsTable createAlias(String alias) {
    return $ReminderCheckInRecordsTable(attachedDatabase, alias);
  }
}

class ReminderCheckInRecord extends DataClass
    implements Insertable<ReminderCheckInRecord> {
  final String localDateKey;
  final String windowId;
  final int windowMinuteOfDay;
  final int evaluatedAtUtcMs;
  final int? opportunityExpiryUtcMs;
  final int? catchUpUntilUtcMs;
  final String? decisionCode;
  final String state;
  final int attemptCount;
  final int? lastAttemptAtUtcMs;
  final int? platformAcceptedAtUtcMs;
  final String? lastErrorCode;
  const ReminderCheckInRecord({
    required this.localDateKey,
    required this.windowId,
    required this.windowMinuteOfDay,
    required this.evaluatedAtUtcMs,
    this.opportunityExpiryUtcMs,
    this.catchUpUntilUtcMs,
    this.decisionCode,
    required this.state,
    required this.attemptCount,
    this.lastAttemptAtUtcMs,
    this.platformAcceptedAtUtcMs,
    this.lastErrorCode,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['local_date_key'] = Variable<String>(localDateKey);
    map['window_id'] = Variable<String>(windowId);
    map['window_minute_of_day'] = Variable<int>(windowMinuteOfDay);
    map['evaluated_at_utc_ms'] = Variable<int>(evaluatedAtUtcMs);
    if (!nullToAbsent || opportunityExpiryUtcMs != null) {
      map['opportunity_expiry_utc_ms'] = Variable<int>(opportunityExpiryUtcMs);
    }
    if (!nullToAbsent || catchUpUntilUtcMs != null) {
      map['catch_up_until_utc_ms'] = Variable<int>(catchUpUntilUtcMs);
    }
    if (!nullToAbsent || decisionCode != null) {
      map['decision_code'] = Variable<String>(decisionCode);
    }
    map['state'] = Variable<String>(state);
    map['attempt_count'] = Variable<int>(attemptCount);
    if (!nullToAbsent || lastAttemptAtUtcMs != null) {
      map['last_attempt_at_utc_ms'] = Variable<int>(lastAttemptAtUtcMs);
    }
    if (!nullToAbsent || platformAcceptedAtUtcMs != null) {
      map['platform_accepted_at_utc_ms'] = Variable<int>(
        platformAcceptedAtUtcMs,
      );
    }
    if (!nullToAbsent || lastErrorCode != null) {
      map['last_error_code'] = Variable<String>(lastErrorCode);
    }
    return map;
  }

  ReminderCheckInRecordsCompanion toCompanion(bool nullToAbsent) {
    return ReminderCheckInRecordsCompanion(
      localDateKey: Value(localDateKey),
      windowId: Value(windowId),
      windowMinuteOfDay: Value(windowMinuteOfDay),
      evaluatedAtUtcMs: Value(evaluatedAtUtcMs),
      opportunityExpiryUtcMs: opportunityExpiryUtcMs == null && nullToAbsent
          ? const Value.absent()
          : Value(opportunityExpiryUtcMs),
      catchUpUntilUtcMs: catchUpUntilUtcMs == null && nullToAbsent
          ? const Value.absent()
          : Value(catchUpUntilUtcMs),
      decisionCode: decisionCode == null && nullToAbsent
          ? const Value.absent()
          : Value(decisionCode),
      state: Value(state),
      attemptCount: Value(attemptCount),
      lastAttemptAtUtcMs: lastAttemptAtUtcMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAttemptAtUtcMs),
      platformAcceptedAtUtcMs: platformAcceptedAtUtcMs == null && nullToAbsent
          ? const Value.absent()
          : Value(platformAcceptedAtUtcMs),
      lastErrorCode: lastErrorCode == null && nullToAbsent
          ? const Value.absent()
          : Value(lastErrorCode),
    );
  }

  factory ReminderCheckInRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderCheckInRecord(
      localDateKey: serializer.fromJson<String>(json['localDateKey']),
      windowId: serializer.fromJson<String>(json['windowId']),
      windowMinuteOfDay: serializer.fromJson<int>(json['windowMinuteOfDay']),
      evaluatedAtUtcMs: serializer.fromJson<int>(json['evaluatedAtUtcMs']),
      opportunityExpiryUtcMs: serializer.fromJson<int?>(
        json['opportunityExpiryUtcMs'],
      ),
      catchUpUntilUtcMs: serializer.fromJson<int?>(json['catchUpUntilUtcMs']),
      decisionCode: serializer.fromJson<String?>(json['decisionCode']),
      state: serializer.fromJson<String>(json['state']),
      attemptCount: serializer.fromJson<int>(json['attemptCount']),
      lastAttemptAtUtcMs: serializer.fromJson<int?>(json['lastAttemptAtUtcMs']),
      platformAcceptedAtUtcMs: serializer.fromJson<int?>(
        json['platformAcceptedAtUtcMs'],
      ),
      lastErrorCode: serializer.fromJson<String?>(json['lastErrorCode']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'localDateKey': serializer.toJson<String>(localDateKey),
      'windowId': serializer.toJson<String>(windowId),
      'windowMinuteOfDay': serializer.toJson<int>(windowMinuteOfDay),
      'evaluatedAtUtcMs': serializer.toJson<int>(evaluatedAtUtcMs),
      'opportunityExpiryUtcMs': serializer.toJson<int?>(opportunityExpiryUtcMs),
      'catchUpUntilUtcMs': serializer.toJson<int?>(catchUpUntilUtcMs),
      'decisionCode': serializer.toJson<String?>(decisionCode),
      'state': serializer.toJson<String>(state),
      'attemptCount': serializer.toJson<int>(attemptCount),
      'lastAttemptAtUtcMs': serializer.toJson<int?>(lastAttemptAtUtcMs),
      'platformAcceptedAtUtcMs': serializer.toJson<int?>(
        platformAcceptedAtUtcMs,
      ),
      'lastErrorCode': serializer.toJson<String?>(lastErrorCode),
    };
  }

  ReminderCheckInRecord copyWith({
    String? localDateKey,
    String? windowId,
    int? windowMinuteOfDay,
    int? evaluatedAtUtcMs,
    Value<int?> opportunityExpiryUtcMs = const Value.absent(),
    Value<int?> catchUpUntilUtcMs = const Value.absent(),
    Value<String?> decisionCode = const Value.absent(),
    String? state,
    int? attemptCount,
    Value<int?> lastAttemptAtUtcMs = const Value.absent(),
    Value<int?> platformAcceptedAtUtcMs = const Value.absent(),
    Value<String?> lastErrorCode = const Value.absent(),
  }) => ReminderCheckInRecord(
    localDateKey: localDateKey ?? this.localDateKey,
    windowId: windowId ?? this.windowId,
    windowMinuteOfDay: windowMinuteOfDay ?? this.windowMinuteOfDay,
    evaluatedAtUtcMs: evaluatedAtUtcMs ?? this.evaluatedAtUtcMs,
    opportunityExpiryUtcMs: opportunityExpiryUtcMs.present
        ? opportunityExpiryUtcMs.value
        : this.opportunityExpiryUtcMs,
    catchUpUntilUtcMs: catchUpUntilUtcMs.present
        ? catchUpUntilUtcMs.value
        : this.catchUpUntilUtcMs,
    decisionCode: decisionCode.present ? decisionCode.value : this.decisionCode,
    state: state ?? this.state,
    attemptCount: attemptCount ?? this.attemptCount,
    lastAttemptAtUtcMs: lastAttemptAtUtcMs.present
        ? lastAttemptAtUtcMs.value
        : this.lastAttemptAtUtcMs,
    platformAcceptedAtUtcMs: platformAcceptedAtUtcMs.present
        ? platformAcceptedAtUtcMs.value
        : this.platformAcceptedAtUtcMs,
    lastErrorCode: lastErrorCode.present
        ? lastErrorCode.value
        : this.lastErrorCode,
  );
  ReminderCheckInRecord copyWithCompanion(
    ReminderCheckInRecordsCompanion data,
  ) {
    return ReminderCheckInRecord(
      localDateKey: data.localDateKey.present
          ? data.localDateKey.value
          : this.localDateKey,
      windowId: data.windowId.present ? data.windowId.value : this.windowId,
      windowMinuteOfDay: data.windowMinuteOfDay.present
          ? data.windowMinuteOfDay.value
          : this.windowMinuteOfDay,
      evaluatedAtUtcMs: data.evaluatedAtUtcMs.present
          ? data.evaluatedAtUtcMs.value
          : this.evaluatedAtUtcMs,
      opportunityExpiryUtcMs: data.opportunityExpiryUtcMs.present
          ? data.opportunityExpiryUtcMs.value
          : this.opportunityExpiryUtcMs,
      catchUpUntilUtcMs: data.catchUpUntilUtcMs.present
          ? data.catchUpUntilUtcMs.value
          : this.catchUpUntilUtcMs,
      decisionCode: data.decisionCode.present
          ? data.decisionCode.value
          : this.decisionCode,
      state: data.state.present ? data.state.value : this.state,
      attemptCount: data.attemptCount.present
          ? data.attemptCount.value
          : this.attemptCount,
      lastAttemptAtUtcMs: data.lastAttemptAtUtcMs.present
          ? data.lastAttemptAtUtcMs.value
          : this.lastAttemptAtUtcMs,
      platformAcceptedAtUtcMs: data.platformAcceptedAtUtcMs.present
          ? data.platformAcceptedAtUtcMs.value
          : this.platformAcceptedAtUtcMs,
      lastErrorCode: data.lastErrorCode.present
          ? data.lastErrorCode.value
          : this.lastErrorCode,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderCheckInRecord(')
          ..write('localDateKey: $localDateKey, ')
          ..write('windowId: $windowId, ')
          ..write('windowMinuteOfDay: $windowMinuteOfDay, ')
          ..write('evaluatedAtUtcMs: $evaluatedAtUtcMs, ')
          ..write('opportunityExpiryUtcMs: $opportunityExpiryUtcMs, ')
          ..write('catchUpUntilUtcMs: $catchUpUntilUtcMs, ')
          ..write('decisionCode: $decisionCode, ')
          ..write('state: $state, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('lastAttemptAtUtcMs: $lastAttemptAtUtcMs, ')
          ..write('platformAcceptedAtUtcMs: $platformAcceptedAtUtcMs, ')
          ..write('lastErrorCode: $lastErrorCode')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    localDateKey,
    windowId,
    windowMinuteOfDay,
    evaluatedAtUtcMs,
    opportunityExpiryUtcMs,
    catchUpUntilUtcMs,
    decisionCode,
    state,
    attemptCount,
    lastAttemptAtUtcMs,
    platformAcceptedAtUtcMs,
    lastErrorCode,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderCheckInRecord &&
          other.localDateKey == this.localDateKey &&
          other.windowId == this.windowId &&
          other.windowMinuteOfDay == this.windowMinuteOfDay &&
          other.evaluatedAtUtcMs == this.evaluatedAtUtcMs &&
          other.opportunityExpiryUtcMs == this.opportunityExpiryUtcMs &&
          other.catchUpUntilUtcMs == this.catchUpUntilUtcMs &&
          other.decisionCode == this.decisionCode &&
          other.state == this.state &&
          other.attemptCount == this.attemptCount &&
          other.lastAttemptAtUtcMs == this.lastAttemptAtUtcMs &&
          other.platformAcceptedAtUtcMs == this.platformAcceptedAtUtcMs &&
          other.lastErrorCode == this.lastErrorCode);
}

class ReminderCheckInRecordsCompanion
    extends UpdateCompanion<ReminderCheckInRecord> {
  final Value<String> localDateKey;
  final Value<String> windowId;
  final Value<int> windowMinuteOfDay;
  final Value<int> evaluatedAtUtcMs;
  final Value<int?> opportunityExpiryUtcMs;
  final Value<int?> catchUpUntilUtcMs;
  final Value<String?> decisionCode;
  final Value<String> state;
  final Value<int> attemptCount;
  final Value<int?> lastAttemptAtUtcMs;
  final Value<int?> platformAcceptedAtUtcMs;
  final Value<String?> lastErrorCode;
  final Value<int> rowid;
  const ReminderCheckInRecordsCompanion({
    this.localDateKey = const Value.absent(),
    this.windowId = const Value.absent(),
    this.windowMinuteOfDay = const Value.absent(),
    this.evaluatedAtUtcMs = const Value.absent(),
    this.opportunityExpiryUtcMs = const Value.absent(),
    this.catchUpUntilUtcMs = const Value.absent(),
    this.decisionCode = const Value.absent(),
    this.state = const Value.absent(),
    this.attemptCount = const Value.absent(),
    this.lastAttemptAtUtcMs = const Value.absent(),
    this.platformAcceptedAtUtcMs = const Value.absent(),
    this.lastErrorCode = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReminderCheckInRecordsCompanion.insert({
    required String localDateKey,
    required String windowId,
    required int windowMinuteOfDay,
    required int evaluatedAtUtcMs,
    this.opportunityExpiryUtcMs = const Value.absent(),
    this.catchUpUntilUtcMs = const Value.absent(),
    this.decisionCode = const Value.absent(),
    required String state,
    required int attemptCount,
    this.lastAttemptAtUtcMs = const Value.absent(),
    this.platformAcceptedAtUtcMs = const Value.absent(),
    this.lastErrorCode = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : localDateKey = Value(localDateKey),
       windowId = Value(windowId),
       windowMinuteOfDay = Value(windowMinuteOfDay),
       evaluatedAtUtcMs = Value(evaluatedAtUtcMs),
       state = Value(state),
       attemptCount = Value(attemptCount);
  static Insertable<ReminderCheckInRecord> custom({
    Expression<String>? localDateKey,
    Expression<String>? windowId,
    Expression<int>? windowMinuteOfDay,
    Expression<int>? evaluatedAtUtcMs,
    Expression<int>? opportunityExpiryUtcMs,
    Expression<int>? catchUpUntilUtcMs,
    Expression<String>? decisionCode,
    Expression<String>? state,
    Expression<int>? attemptCount,
    Expression<int>? lastAttemptAtUtcMs,
    Expression<int>? platformAcceptedAtUtcMs,
    Expression<String>? lastErrorCode,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (localDateKey != null) 'local_date_key': localDateKey,
      if (windowId != null) 'window_id': windowId,
      if (windowMinuteOfDay != null) 'window_minute_of_day': windowMinuteOfDay,
      if (evaluatedAtUtcMs != null) 'evaluated_at_utc_ms': evaluatedAtUtcMs,
      if (opportunityExpiryUtcMs != null)
        'opportunity_expiry_utc_ms': opportunityExpiryUtcMs,
      if (catchUpUntilUtcMs != null) 'catch_up_until_utc_ms': catchUpUntilUtcMs,
      if (decisionCode != null) 'decision_code': decisionCode,
      if (state != null) 'state': state,
      if (attemptCount != null) 'attempt_count': attemptCount,
      if (lastAttemptAtUtcMs != null)
        'last_attempt_at_utc_ms': lastAttemptAtUtcMs,
      if (platformAcceptedAtUtcMs != null)
        'platform_accepted_at_utc_ms': platformAcceptedAtUtcMs,
      if (lastErrorCode != null) 'last_error_code': lastErrorCode,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReminderCheckInRecordsCompanion copyWith({
    Value<String>? localDateKey,
    Value<String>? windowId,
    Value<int>? windowMinuteOfDay,
    Value<int>? evaluatedAtUtcMs,
    Value<int?>? opportunityExpiryUtcMs,
    Value<int?>? catchUpUntilUtcMs,
    Value<String?>? decisionCode,
    Value<String>? state,
    Value<int>? attemptCount,
    Value<int?>? lastAttemptAtUtcMs,
    Value<int?>? platformAcceptedAtUtcMs,
    Value<String?>? lastErrorCode,
    Value<int>? rowid,
  }) {
    return ReminderCheckInRecordsCompanion(
      localDateKey: localDateKey ?? this.localDateKey,
      windowId: windowId ?? this.windowId,
      windowMinuteOfDay: windowMinuteOfDay ?? this.windowMinuteOfDay,
      evaluatedAtUtcMs: evaluatedAtUtcMs ?? this.evaluatedAtUtcMs,
      opportunityExpiryUtcMs:
          opportunityExpiryUtcMs ?? this.opportunityExpiryUtcMs,
      catchUpUntilUtcMs: catchUpUntilUtcMs ?? this.catchUpUntilUtcMs,
      decisionCode: decisionCode ?? this.decisionCode,
      state: state ?? this.state,
      attemptCount: attemptCount ?? this.attemptCount,
      lastAttemptAtUtcMs: lastAttemptAtUtcMs ?? this.lastAttemptAtUtcMs,
      platformAcceptedAtUtcMs:
          platformAcceptedAtUtcMs ?? this.platformAcceptedAtUtcMs,
      lastErrorCode: lastErrorCode ?? this.lastErrorCode,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (localDateKey.present) {
      map['local_date_key'] = Variable<String>(localDateKey.value);
    }
    if (windowId.present) {
      map['window_id'] = Variable<String>(windowId.value);
    }
    if (windowMinuteOfDay.present) {
      map['window_minute_of_day'] = Variable<int>(windowMinuteOfDay.value);
    }
    if (evaluatedAtUtcMs.present) {
      map['evaluated_at_utc_ms'] = Variable<int>(evaluatedAtUtcMs.value);
    }
    if (opportunityExpiryUtcMs.present) {
      map['opportunity_expiry_utc_ms'] = Variable<int>(
        opportunityExpiryUtcMs.value,
      );
    }
    if (catchUpUntilUtcMs.present) {
      map['catch_up_until_utc_ms'] = Variable<int>(catchUpUntilUtcMs.value);
    }
    if (decisionCode.present) {
      map['decision_code'] = Variable<String>(decisionCode.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (attemptCount.present) {
      map['attempt_count'] = Variable<int>(attemptCount.value);
    }
    if (lastAttemptAtUtcMs.present) {
      map['last_attempt_at_utc_ms'] = Variable<int>(lastAttemptAtUtcMs.value);
    }
    if (platformAcceptedAtUtcMs.present) {
      map['platform_accepted_at_utc_ms'] = Variable<int>(
        platformAcceptedAtUtcMs.value,
      );
    }
    if (lastErrorCode.present) {
      map['last_error_code'] = Variable<String>(lastErrorCode.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderCheckInRecordsCompanion(')
          ..write('localDateKey: $localDateKey, ')
          ..write('windowId: $windowId, ')
          ..write('windowMinuteOfDay: $windowMinuteOfDay, ')
          ..write('evaluatedAtUtcMs: $evaluatedAtUtcMs, ')
          ..write('opportunityExpiryUtcMs: $opportunityExpiryUtcMs, ')
          ..write('catchUpUntilUtcMs: $catchUpUntilUtcMs, ')
          ..write('decisionCode: $decisionCode, ')
          ..write('state: $state, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('lastAttemptAtUtcMs: $lastAttemptAtUtcMs, ')
          ..write('platformAcceptedAtUtcMs: $platformAcceptedAtUtcMs, ')
          ..write('lastErrorCode: $lastErrorCode, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReminderWorkAttemptsTable extends ReminderWorkAttempts
    with TableInfo<$ReminderWorkAttemptsTable, ReminderWorkAttempt> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReminderWorkAttemptsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _localDateKeyMeta = const VerificationMeta(
    'localDateKey',
  );
  @override
  late final GeneratedColumn<String> localDateKey = GeneratedColumn<String>(
    'local_date_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _windowIdMeta = const VerificationMeta(
    'windowId',
  );
  @override
  late final GeneratedColumn<String> windowId = GeneratedColumn<String>(
    'window_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scheduledStartUtcMsMeta =
      const VerificationMeta('scheduledStartUtcMs');
  @override
  late final GeneratedColumn<int> scheduledStartUtcMs = GeneratedColumn<int>(
    'scheduled_start_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _originalExpiryUtcMsMeta =
      const VerificationMeta('originalExpiryUtcMs');
  @override
  late final GeneratedColumn<int> originalExpiryUtcMs = GeneratedColumn<int>(
    'original_expiry_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _catchUpUntilUtcMsMeta = const VerificationMeta(
    'catchUpUntilUtcMs',
  );
  @override
  late final GeneratedColumn<int> catchUpUntilUtcMs = GeneratedColumn<int>(
    'catch_up_until_utc_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _attemptCountMeta = const VerificationMeta(
    'attemptCount',
  );
  @override
  late final GeneratedColumn<int> attemptCount = GeneratedColumn<int>(
    'attempt_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _opportunityStateMeta = const VerificationMeta(
    'opportunityState',
  );
  @override
  late final GeneratedColumn<String> opportunityState = GeneratedColumn<String>(
    'opportunity_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _coalescedIntoWindowIdMeta =
      const VerificationMeta('coalescedIntoWindowId');
  @override
  late final GeneratedColumn<String> coalescedIntoWindowId =
      GeneratedColumn<String>(
        'coalesced_into_window_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _inProgressMeta = const VerificationMeta(
    'inProgress',
  );
  @override
  late final GeneratedColumn<bool> inProgress = GeneratedColumn<bool>(
    'in_progress',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("in_progress" IN (0, 1))',
    ),
  );
  static const VerificationMeta _ownerProcessIdMeta = const VerificationMeta(
    'ownerProcessId',
  );
  @override
  late final GeneratedColumn<int> ownerProcessId = GeneratedColumn<int>(
    'owner_process_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _leaseUntilUtcMsMeta = const VerificationMeta(
    'leaseUntilUtcMs',
  );
  @override
  late final GeneratedColumn<int> leaseUntilUtcMs = GeneratedColumn<int>(
    'lease_until_utc_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtUtcMsMeta = const VerificationMeta(
    'updatedAtUtcMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtUtcMs = GeneratedColumn<int>(
    'updated_at_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    localDateKey,
    windowId,
    scheduledStartUtcMs,
    originalExpiryUtcMs,
    catchUpUntilUtcMs,
    attemptCount,
    opportunityState,
    coalescedIntoWindowId,
    inProgress,
    ownerProcessId,
    leaseUntilUtcMs,
    updatedAtUtcMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_work_attempts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderWorkAttempt> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('local_date_key')) {
      context.handle(
        _localDateKeyMeta,
        localDateKey.isAcceptableOrUnknown(
          data['local_date_key']!,
          _localDateKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_localDateKeyMeta);
    }
    if (data.containsKey('window_id')) {
      context.handle(
        _windowIdMeta,
        windowId.isAcceptableOrUnknown(data['window_id']!, _windowIdMeta),
      );
    } else if (isInserting) {
      context.missing(_windowIdMeta);
    }
    if (data.containsKey('scheduled_start_utc_ms')) {
      context.handle(
        _scheduledStartUtcMsMeta,
        scheduledStartUtcMs.isAcceptableOrUnknown(
          data['scheduled_start_utc_ms']!,
          _scheduledStartUtcMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledStartUtcMsMeta);
    }
    if (data.containsKey('original_expiry_utc_ms')) {
      context.handle(
        _originalExpiryUtcMsMeta,
        originalExpiryUtcMs.isAcceptableOrUnknown(
          data['original_expiry_utc_ms']!,
          _originalExpiryUtcMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_originalExpiryUtcMsMeta);
    }
    if (data.containsKey('catch_up_until_utc_ms')) {
      context.handle(
        _catchUpUntilUtcMsMeta,
        catchUpUntilUtcMs.isAcceptableOrUnknown(
          data['catch_up_until_utc_ms']!,
          _catchUpUntilUtcMsMeta,
        ),
      );
    }
    if (data.containsKey('attempt_count')) {
      context.handle(
        _attemptCountMeta,
        attemptCount.isAcceptableOrUnknown(
          data['attempt_count']!,
          _attemptCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_attemptCountMeta);
    }
    if (data.containsKey('opportunity_state')) {
      context.handle(
        _opportunityStateMeta,
        opportunityState.isAcceptableOrUnknown(
          data['opportunity_state']!,
          _opportunityStateMeta,
        ),
      );
    }
    if (data.containsKey('coalesced_into_window_id')) {
      context.handle(
        _coalescedIntoWindowIdMeta,
        coalescedIntoWindowId.isAcceptableOrUnknown(
          data['coalesced_into_window_id']!,
          _coalescedIntoWindowIdMeta,
        ),
      );
    }
    if (data.containsKey('in_progress')) {
      context.handle(
        _inProgressMeta,
        inProgress.isAcceptableOrUnknown(data['in_progress']!, _inProgressMeta),
      );
    } else if (isInserting) {
      context.missing(_inProgressMeta);
    }
    if (data.containsKey('owner_process_id')) {
      context.handle(
        _ownerProcessIdMeta,
        ownerProcessId.isAcceptableOrUnknown(
          data['owner_process_id']!,
          _ownerProcessIdMeta,
        ),
      );
    }
    if (data.containsKey('lease_until_utc_ms')) {
      context.handle(
        _leaseUntilUtcMsMeta,
        leaseUntilUtcMs.isAcceptableOrUnknown(
          data['lease_until_utc_ms']!,
          _leaseUntilUtcMsMeta,
        ),
      );
    }
    if (data.containsKey('updated_at_utc_ms')) {
      context.handle(
        _updatedAtUtcMsMeta,
        updatedAtUtcMs.isAcceptableOrUnknown(
          data['updated_at_utc_ms']!,
          _updatedAtUtcMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtUtcMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {localDateKey, windowId};
  @override
  ReminderWorkAttempt map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderWorkAttempt(
      localDateKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_date_key'],
      )!,
      windowId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}window_id'],
      )!,
      scheduledStartUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scheduled_start_utc_ms'],
      )!,
      originalExpiryUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}original_expiry_utc_ms'],
      )!,
      catchUpUntilUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}catch_up_until_utc_ms'],
      ),
      attemptCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempt_count'],
      )!,
      opportunityState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}opportunity_state'],
      )!,
      coalescedIntoWindowId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}coalesced_into_window_id'],
      ),
      inProgress: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}in_progress'],
      )!,
      ownerProcessId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}owner_process_id'],
      ),
      leaseUntilUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}lease_until_utc_ms'],
      ),
      updatedAtUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_utc_ms'],
      )!,
    );
  }

  @override
  $ReminderWorkAttemptsTable createAlias(String alias) {
    return $ReminderWorkAttemptsTable(attachedDatabase, alias);
  }
}

class ReminderWorkAttempt extends DataClass
    implements Insertable<ReminderWorkAttempt> {
  final String localDateKey;
  final String windowId;
  final int scheduledStartUtcMs;
  final int originalExpiryUtcMs;
  final int? catchUpUntilUtcMs;
  final int attemptCount;
  final String opportunityState;
  final String? coalescedIntoWindowId;
  final bool inProgress;
  final int? ownerProcessId;
  final int? leaseUntilUtcMs;
  final int updatedAtUtcMs;
  const ReminderWorkAttempt({
    required this.localDateKey,
    required this.windowId,
    required this.scheduledStartUtcMs,
    required this.originalExpiryUtcMs,
    this.catchUpUntilUtcMs,
    required this.attemptCount,
    required this.opportunityState,
    this.coalescedIntoWindowId,
    required this.inProgress,
    this.ownerProcessId,
    this.leaseUntilUtcMs,
    required this.updatedAtUtcMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['local_date_key'] = Variable<String>(localDateKey);
    map['window_id'] = Variable<String>(windowId);
    map['scheduled_start_utc_ms'] = Variable<int>(scheduledStartUtcMs);
    map['original_expiry_utc_ms'] = Variable<int>(originalExpiryUtcMs);
    if (!nullToAbsent || catchUpUntilUtcMs != null) {
      map['catch_up_until_utc_ms'] = Variable<int>(catchUpUntilUtcMs);
    }
    map['attempt_count'] = Variable<int>(attemptCount);
    map['opportunity_state'] = Variable<String>(opportunityState);
    if (!nullToAbsent || coalescedIntoWindowId != null) {
      map['coalesced_into_window_id'] = Variable<String>(coalescedIntoWindowId);
    }
    map['in_progress'] = Variable<bool>(inProgress);
    if (!nullToAbsent || ownerProcessId != null) {
      map['owner_process_id'] = Variable<int>(ownerProcessId);
    }
    if (!nullToAbsent || leaseUntilUtcMs != null) {
      map['lease_until_utc_ms'] = Variable<int>(leaseUntilUtcMs);
    }
    map['updated_at_utc_ms'] = Variable<int>(updatedAtUtcMs);
    return map;
  }

  ReminderWorkAttemptsCompanion toCompanion(bool nullToAbsent) {
    return ReminderWorkAttemptsCompanion(
      localDateKey: Value(localDateKey),
      windowId: Value(windowId),
      scheduledStartUtcMs: Value(scheduledStartUtcMs),
      originalExpiryUtcMs: Value(originalExpiryUtcMs),
      catchUpUntilUtcMs: catchUpUntilUtcMs == null && nullToAbsent
          ? const Value.absent()
          : Value(catchUpUntilUtcMs),
      attemptCount: Value(attemptCount),
      opportunityState: Value(opportunityState),
      coalescedIntoWindowId: coalescedIntoWindowId == null && nullToAbsent
          ? const Value.absent()
          : Value(coalescedIntoWindowId),
      inProgress: Value(inProgress),
      ownerProcessId: ownerProcessId == null && nullToAbsent
          ? const Value.absent()
          : Value(ownerProcessId),
      leaseUntilUtcMs: leaseUntilUtcMs == null && nullToAbsent
          ? const Value.absent()
          : Value(leaseUntilUtcMs),
      updatedAtUtcMs: Value(updatedAtUtcMs),
    );
  }

  factory ReminderWorkAttempt.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderWorkAttempt(
      localDateKey: serializer.fromJson<String>(json['localDateKey']),
      windowId: serializer.fromJson<String>(json['windowId']),
      scheduledStartUtcMs: serializer.fromJson<int>(
        json['scheduledStartUtcMs'],
      ),
      originalExpiryUtcMs: serializer.fromJson<int>(
        json['originalExpiryUtcMs'],
      ),
      catchUpUntilUtcMs: serializer.fromJson<int?>(json['catchUpUntilUtcMs']),
      attemptCount: serializer.fromJson<int>(json['attemptCount']),
      opportunityState: serializer.fromJson<String>(json['opportunityState']),
      coalescedIntoWindowId: serializer.fromJson<String?>(
        json['coalescedIntoWindowId'],
      ),
      inProgress: serializer.fromJson<bool>(json['inProgress']),
      ownerProcessId: serializer.fromJson<int?>(json['ownerProcessId']),
      leaseUntilUtcMs: serializer.fromJson<int?>(json['leaseUntilUtcMs']),
      updatedAtUtcMs: serializer.fromJson<int>(json['updatedAtUtcMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'localDateKey': serializer.toJson<String>(localDateKey),
      'windowId': serializer.toJson<String>(windowId),
      'scheduledStartUtcMs': serializer.toJson<int>(scheduledStartUtcMs),
      'originalExpiryUtcMs': serializer.toJson<int>(originalExpiryUtcMs),
      'catchUpUntilUtcMs': serializer.toJson<int?>(catchUpUntilUtcMs),
      'attemptCount': serializer.toJson<int>(attemptCount),
      'opportunityState': serializer.toJson<String>(opportunityState),
      'coalescedIntoWindowId': serializer.toJson<String?>(
        coalescedIntoWindowId,
      ),
      'inProgress': serializer.toJson<bool>(inProgress),
      'ownerProcessId': serializer.toJson<int?>(ownerProcessId),
      'leaseUntilUtcMs': serializer.toJson<int?>(leaseUntilUtcMs),
      'updatedAtUtcMs': serializer.toJson<int>(updatedAtUtcMs),
    };
  }

  ReminderWorkAttempt copyWith({
    String? localDateKey,
    String? windowId,
    int? scheduledStartUtcMs,
    int? originalExpiryUtcMs,
    Value<int?> catchUpUntilUtcMs = const Value.absent(),
    int? attemptCount,
    String? opportunityState,
    Value<String?> coalescedIntoWindowId = const Value.absent(),
    bool? inProgress,
    Value<int?> ownerProcessId = const Value.absent(),
    Value<int?> leaseUntilUtcMs = const Value.absent(),
    int? updatedAtUtcMs,
  }) => ReminderWorkAttempt(
    localDateKey: localDateKey ?? this.localDateKey,
    windowId: windowId ?? this.windowId,
    scheduledStartUtcMs: scheduledStartUtcMs ?? this.scheduledStartUtcMs,
    originalExpiryUtcMs: originalExpiryUtcMs ?? this.originalExpiryUtcMs,
    catchUpUntilUtcMs: catchUpUntilUtcMs.present
        ? catchUpUntilUtcMs.value
        : this.catchUpUntilUtcMs,
    attemptCount: attemptCount ?? this.attemptCount,
    opportunityState: opportunityState ?? this.opportunityState,
    coalescedIntoWindowId: coalescedIntoWindowId.present
        ? coalescedIntoWindowId.value
        : this.coalescedIntoWindowId,
    inProgress: inProgress ?? this.inProgress,
    ownerProcessId: ownerProcessId.present
        ? ownerProcessId.value
        : this.ownerProcessId,
    leaseUntilUtcMs: leaseUntilUtcMs.present
        ? leaseUntilUtcMs.value
        : this.leaseUntilUtcMs,
    updatedAtUtcMs: updatedAtUtcMs ?? this.updatedAtUtcMs,
  );
  ReminderWorkAttempt copyWithCompanion(ReminderWorkAttemptsCompanion data) {
    return ReminderWorkAttempt(
      localDateKey: data.localDateKey.present
          ? data.localDateKey.value
          : this.localDateKey,
      windowId: data.windowId.present ? data.windowId.value : this.windowId,
      scheduledStartUtcMs: data.scheduledStartUtcMs.present
          ? data.scheduledStartUtcMs.value
          : this.scheduledStartUtcMs,
      originalExpiryUtcMs: data.originalExpiryUtcMs.present
          ? data.originalExpiryUtcMs.value
          : this.originalExpiryUtcMs,
      catchUpUntilUtcMs: data.catchUpUntilUtcMs.present
          ? data.catchUpUntilUtcMs.value
          : this.catchUpUntilUtcMs,
      attemptCount: data.attemptCount.present
          ? data.attemptCount.value
          : this.attemptCount,
      opportunityState: data.opportunityState.present
          ? data.opportunityState.value
          : this.opportunityState,
      coalescedIntoWindowId: data.coalescedIntoWindowId.present
          ? data.coalescedIntoWindowId.value
          : this.coalescedIntoWindowId,
      inProgress: data.inProgress.present
          ? data.inProgress.value
          : this.inProgress,
      ownerProcessId: data.ownerProcessId.present
          ? data.ownerProcessId.value
          : this.ownerProcessId,
      leaseUntilUtcMs: data.leaseUntilUtcMs.present
          ? data.leaseUntilUtcMs.value
          : this.leaseUntilUtcMs,
      updatedAtUtcMs: data.updatedAtUtcMs.present
          ? data.updatedAtUtcMs.value
          : this.updatedAtUtcMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderWorkAttempt(')
          ..write('localDateKey: $localDateKey, ')
          ..write('windowId: $windowId, ')
          ..write('scheduledStartUtcMs: $scheduledStartUtcMs, ')
          ..write('originalExpiryUtcMs: $originalExpiryUtcMs, ')
          ..write('catchUpUntilUtcMs: $catchUpUntilUtcMs, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('opportunityState: $opportunityState, ')
          ..write('coalescedIntoWindowId: $coalescedIntoWindowId, ')
          ..write('inProgress: $inProgress, ')
          ..write('ownerProcessId: $ownerProcessId, ')
          ..write('leaseUntilUtcMs: $leaseUntilUtcMs, ')
          ..write('updatedAtUtcMs: $updatedAtUtcMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    localDateKey,
    windowId,
    scheduledStartUtcMs,
    originalExpiryUtcMs,
    catchUpUntilUtcMs,
    attemptCount,
    opportunityState,
    coalescedIntoWindowId,
    inProgress,
    ownerProcessId,
    leaseUntilUtcMs,
    updatedAtUtcMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderWorkAttempt &&
          other.localDateKey == this.localDateKey &&
          other.windowId == this.windowId &&
          other.scheduledStartUtcMs == this.scheduledStartUtcMs &&
          other.originalExpiryUtcMs == this.originalExpiryUtcMs &&
          other.catchUpUntilUtcMs == this.catchUpUntilUtcMs &&
          other.attemptCount == this.attemptCount &&
          other.opportunityState == this.opportunityState &&
          other.coalescedIntoWindowId == this.coalescedIntoWindowId &&
          other.inProgress == this.inProgress &&
          other.ownerProcessId == this.ownerProcessId &&
          other.leaseUntilUtcMs == this.leaseUntilUtcMs &&
          other.updatedAtUtcMs == this.updatedAtUtcMs);
}

class ReminderWorkAttemptsCompanion
    extends UpdateCompanion<ReminderWorkAttempt> {
  final Value<String> localDateKey;
  final Value<String> windowId;
  final Value<int> scheduledStartUtcMs;
  final Value<int> originalExpiryUtcMs;
  final Value<int?> catchUpUntilUtcMs;
  final Value<int> attemptCount;
  final Value<String> opportunityState;
  final Value<String?> coalescedIntoWindowId;
  final Value<bool> inProgress;
  final Value<int?> ownerProcessId;
  final Value<int?> leaseUntilUtcMs;
  final Value<int> updatedAtUtcMs;
  final Value<int> rowid;
  const ReminderWorkAttemptsCompanion({
    this.localDateKey = const Value.absent(),
    this.windowId = const Value.absent(),
    this.scheduledStartUtcMs = const Value.absent(),
    this.originalExpiryUtcMs = const Value.absent(),
    this.catchUpUntilUtcMs = const Value.absent(),
    this.attemptCount = const Value.absent(),
    this.opportunityState = const Value.absent(),
    this.coalescedIntoWindowId = const Value.absent(),
    this.inProgress = const Value.absent(),
    this.ownerProcessId = const Value.absent(),
    this.leaseUntilUtcMs = const Value.absent(),
    this.updatedAtUtcMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReminderWorkAttemptsCompanion.insert({
    required String localDateKey,
    required String windowId,
    required int scheduledStartUtcMs,
    required int originalExpiryUtcMs,
    this.catchUpUntilUtcMs = const Value.absent(),
    required int attemptCount,
    this.opportunityState = const Value.absent(),
    this.coalescedIntoWindowId = const Value.absent(),
    required bool inProgress,
    this.ownerProcessId = const Value.absent(),
    this.leaseUntilUtcMs = const Value.absent(),
    required int updatedAtUtcMs,
    this.rowid = const Value.absent(),
  }) : localDateKey = Value(localDateKey),
       windowId = Value(windowId),
       scheduledStartUtcMs = Value(scheduledStartUtcMs),
       originalExpiryUtcMs = Value(originalExpiryUtcMs),
       attemptCount = Value(attemptCount),
       inProgress = Value(inProgress),
       updatedAtUtcMs = Value(updatedAtUtcMs);
  static Insertable<ReminderWorkAttempt> custom({
    Expression<String>? localDateKey,
    Expression<String>? windowId,
    Expression<int>? scheduledStartUtcMs,
    Expression<int>? originalExpiryUtcMs,
    Expression<int>? catchUpUntilUtcMs,
    Expression<int>? attemptCount,
    Expression<String>? opportunityState,
    Expression<String>? coalescedIntoWindowId,
    Expression<bool>? inProgress,
    Expression<int>? ownerProcessId,
    Expression<int>? leaseUntilUtcMs,
    Expression<int>? updatedAtUtcMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (localDateKey != null) 'local_date_key': localDateKey,
      if (windowId != null) 'window_id': windowId,
      if (scheduledStartUtcMs != null)
        'scheduled_start_utc_ms': scheduledStartUtcMs,
      if (originalExpiryUtcMs != null)
        'original_expiry_utc_ms': originalExpiryUtcMs,
      if (catchUpUntilUtcMs != null) 'catch_up_until_utc_ms': catchUpUntilUtcMs,
      if (attemptCount != null) 'attempt_count': attemptCount,
      if (opportunityState != null) 'opportunity_state': opportunityState,
      if (coalescedIntoWindowId != null)
        'coalesced_into_window_id': coalescedIntoWindowId,
      if (inProgress != null) 'in_progress': inProgress,
      if (ownerProcessId != null) 'owner_process_id': ownerProcessId,
      if (leaseUntilUtcMs != null) 'lease_until_utc_ms': leaseUntilUtcMs,
      if (updatedAtUtcMs != null) 'updated_at_utc_ms': updatedAtUtcMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReminderWorkAttemptsCompanion copyWith({
    Value<String>? localDateKey,
    Value<String>? windowId,
    Value<int>? scheduledStartUtcMs,
    Value<int>? originalExpiryUtcMs,
    Value<int?>? catchUpUntilUtcMs,
    Value<int>? attemptCount,
    Value<String>? opportunityState,
    Value<String?>? coalescedIntoWindowId,
    Value<bool>? inProgress,
    Value<int?>? ownerProcessId,
    Value<int?>? leaseUntilUtcMs,
    Value<int>? updatedAtUtcMs,
    Value<int>? rowid,
  }) {
    return ReminderWorkAttemptsCompanion(
      localDateKey: localDateKey ?? this.localDateKey,
      windowId: windowId ?? this.windowId,
      scheduledStartUtcMs: scheduledStartUtcMs ?? this.scheduledStartUtcMs,
      originalExpiryUtcMs: originalExpiryUtcMs ?? this.originalExpiryUtcMs,
      catchUpUntilUtcMs: catchUpUntilUtcMs ?? this.catchUpUntilUtcMs,
      attemptCount: attemptCount ?? this.attemptCount,
      opportunityState: opportunityState ?? this.opportunityState,
      coalescedIntoWindowId:
          coalescedIntoWindowId ?? this.coalescedIntoWindowId,
      inProgress: inProgress ?? this.inProgress,
      ownerProcessId: ownerProcessId ?? this.ownerProcessId,
      leaseUntilUtcMs: leaseUntilUtcMs ?? this.leaseUntilUtcMs,
      updatedAtUtcMs: updatedAtUtcMs ?? this.updatedAtUtcMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (localDateKey.present) {
      map['local_date_key'] = Variable<String>(localDateKey.value);
    }
    if (windowId.present) {
      map['window_id'] = Variable<String>(windowId.value);
    }
    if (scheduledStartUtcMs.present) {
      map['scheduled_start_utc_ms'] = Variable<int>(scheduledStartUtcMs.value);
    }
    if (originalExpiryUtcMs.present) {
      map['original_expiry_utc_ms'] = Variable<int>(originalExpiryUtcMs.value);
    }
    if (catchUpUntilUtcMs.present) {
      map['catch_up_until_utc_ms'] = Variable<int>(catchUpUntilUtcMs.value);
    }
    if (attemptCount.present) {
      map['attempt_count'] = Variable<int>(attemptCount.value);
    }
    if (opportunityState.present) {
      map['opportunity_state'] = Variable<String>(opportunityState.value);
    }
    if (coalescedIntoWindowId.present) {
      map['coalesced_into_window_id'] = Variable<String>(
        coalescedIntoWindowId.value,
      );
    }
    if (inProgress.present) {
      map['in_progress'] = Variable<bool>(inProgress.value);
    }
    if (ownerProcessId.present) {
      map['owner_process_id'] = Variable<int>(ownerProcessId.value);
    }
    if (leaseUntilUtcMs.present) {
      map['lease_until_utc_ms'] = Variable<int>(leaseUntilUtcMs.value);
    }
    if (updatedAtUtcMs.present) {
      map['updated_at_utc_ms'] = Variable<int>(updatedAtUtcMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderWorkAttemptsCompanion(')
          ..write('localDateKey: $localDateKey, ')
          ..write('windowId: $windowId, ')
          ..write('scheduledStartUtcMs: $scheduledStartUtcMs, ')
          ..write('originalExpiryUtcMs: $originalExpiryUtcMs, ')
          ..write('catchUpUntilUtcMs: $catchUpUntilUtcMs, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('opportunityState: $opportunityState, ')
          ..write('coalescedIntoWindowId: $coalescedIntoWindowId, ')
          ..write('inProgress: $inProgress, ')
          ..write('ownerProcessId: $ownerProcessId, ')
          ..write('leaseUntilUtcMs: $leaseUntilUtcMs, ')
          ..write('updatedAtUtcMs: $updatedAtUtcMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReminderExecutionEventsTable extends ReminderExecutionEvents
    with TableInfo<$ReminderExecutionEventsTable, ReminderExecutionEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReminderExecutionEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<String> eventId = GeneratedColumn<String>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _executionIdMeta = const VerificationMeta(
    'executionId',
  );
  @override
  late final GeneratedColumn<String> executionId = GeneratedColumn<String>(
    'execution_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _opportunityKeyMeta = const VerificationMeta(
    'opportunityKey',
  );
  @override
  late final GeneratedColumn<String> opportunityKey = GeneratedColumn<String>(
    'opportunity_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _occurredAtUtcMsMeta = const VerificationMeta(
    'occurredAtUtcMs',
  );
  @override
  late final GeneratedColumn<int> occurredAtUtcMs = GeneratedColumn<int>(
    'occurred_at_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localDateKeyMeta = const VerificationMeta(
    'localDateKey',
  );
  @override
  late final GeneratedColumn<String> localDateKey = GeneratedColumn<String>(
    'local_date_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _windowIdMeta = const VerificationMeta(
    'windowId',
  );
  @override
  late final GeneratedColumn<String> windowId = GeneratedColumn<String>(
    'window_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scheduledStartUtcMsMeta =
      const VerificationMeta('scheduledStartUtcMs');
  @override
  late final GeneratedColumn<int> scheduledStartUtcMs = GeneratedColumn<int>(
    'scheduled_start_utc_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _originalExpiryUtcMsMeta =
      const VerificationMeta('originalExpiryUtcMs');
  @override
  late final GeneratedColumn<int> originalExpiryUtcMs = GeneratedColumn<int>(
    'original_expiry_utc_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _catchUpUntilUtcMsMeta = const VerificationMeta(
    'catchUpUntilUtcMs',
  );
  @override
  late final GeneratedColumn<int> catchUpUntilUtcMs = GeneratedColumn<int>(
    'catch_up_until_utc_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _evaluationAtUtcMsMeta = const VerificationMeta(
    'evaluationAtUtcMs',
  );
  @override
  late final GeneratedColumn<int> evaluationAtUtcMs = GeneratedColumn<int>(
    'evaluation_at_utc_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _outcomeCodeMeta = const VerificationMeta(
    'outcomeCode',
  );
  @override
  late final GeneratedColumn<String> outcomeCode = GeneratedColumn<String>(
    'outcome_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reasonCodeMeta = const VerificationMeta(
    'reasonCode',
  );
  @override
  late final GeneratedColumn<String> reasonCode = GeneratedColumn<String>(
    'reason_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _opportunityExpiredMeta =
      const VerificationMeta('opportunityExpired');
  @override
  late final GeneratedColumn<bool> opportunityExpired = GeneratedColumn<bool>(
    'opportunity_expired',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("opportunity_expired" IN (0, 1))',
    ),
  );
  static const VerificationMeta _attemptReservationStatusMeta =
      const VerificationMeta('attemptReservationStatus');
  @override
  late final GeneratedColumn<String> attemptReservationStatus =
      GeneratedColumn<String>(
        'attempt_reservation_status',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _attemptCountMeta = const VerificationMeta(
    'attemptCount',
  );
  @override
  late final GeneratedColumn<int> attemptCount = GeneratedColumn<int>(
    'attempt_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eligiblePendingTaskCountMeta =
      const VerificationMeta('eligiblePendingTaskCount');
  @override
  late final GeneratedColumn<int> eligiblePendingTaskCount =
      GeneratedColumn<int>(
        'eligible_pending_task_count',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _contentProviderIdMeta = const VerificationMeta(
    'contentProviderId',
  );
  @override
  late final GeneratedColumn<String> contentProviderId =
      GeneratedColumn<String>(
        'content_provider_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _contentCategoryMeta = const VerificationMeta(
    'contentCategory',
  );
  @override
  late final GeneratedColumn<String> contentCategory = GeneratedColumn<String>(
    'content_category',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _errorTypeMeta = const VerificationMeta(
    'errorType',
  );
  @override
  late final GeneratedColumn<String> errorType = GeneratedColumn<String>(
    'error_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    eventId,
    executionId,
    opportunityKey,
    eventType,
    occurredAtUtcMs,
    localDateKey,
    windowId,
    scheduledStartUtcMs,
    originalExpiryUtcMs,
    catchUpUntilUtcMs,
    evaluationAtUtcMs,
    outcomeCode,
    reasonCode,
    opportunityExpired,
    attemptReservationStatus,
    attemptCount,
    eligiblePendingTaskCount,
    contentProviderId,
    contentCategory,
    durationMs,
    errorType,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_execution_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderExecutionEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('execution_id')) {
      context.handle(
        _executionIdMeta,
        executionId.isAcceptableOrUnknown(
          data['execution_id']!,
          _executionIdMeta,
        ),
      );
    }
    if (data.containsKey('opportunity_key')) {
      context.handle(
        _opportunityKeyMeta,
        opportunityKey.isAcceptableOrUnknown(
          data['opportunity_key']!,
          _opportunityKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_opportunityKeyMeta);
    }
    if (data.containsKey('event_type')) {
      context.handle(
        _eventTypeMeta,
        eventType.isAcceptableOrUnknown(data['event_type']!, _eventTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_eventTypeMeta);
    }
    if (data.containsKey('occurred_at_utc_ms')) {
      context.handle(
        _occurredAtUtcMsMeta,
        occurredAtUtcMs.isAcceptableOrUnknown(
          data['occurred_at_utc_ms']!,
          _occurredAtUtcMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_occurredAtUtcMsMeta);
    }
    if (data.containsKey('local_date_key')) {
      context.handle(
        _localDateKeyMeta,
        localDateKey.isAcceptableOrUnknown(
          data['local_date_key']!,
          _localDateKeyMeta,
        ),
      );
    }
    if (data.containsKey('window_id')) {
      context.handle(
        _windowIdMeta,
        windowId.isAcceptableOrUnknown(data['window_id']!, _windowIdMeta),
      );
    }
    if (data.containsKey('scheduled_start_utc_ms')) {
      context.handle(
        _scheduledStartUtcMsMeta,
        scheduledStartUtcMs.isAcceptableOrUnknown(
          data['scheduled_start_utc_ms']!,
          _scheduledStartUtcMsMeta,
        ),
      );
    }
    if (data.containsKey('original_expiry_utc_ms')) {
      context.handle(
        _originalExpiryUtcMsMeta,
        originalExpiryUtcMs.isAcceptableOrUnknown(
          data['original_expiry_utc_ms']!,
          _originalExpiryUtcMsMeta,
        ),
      );
    }
    if (data.containsKey('catch_up_until_utc_ms')) {
      context.handle(
        _catchUpUntilUtcMsMeta,
        catchUpUntilUtcMs.isAcceptableOrUnknown(
          data['catch_up_until_utc_ms']!,
          _catchUpUntilUtcMsMeta,
        ),
      );
    }
    if (data.containsKey('evaluation_at_utc_ms')) {
      context.handle(
        _evaluationAtUtcMsMeta,
        evaluationAtUtcMs.isAcceptableOrUnknown(
          data['evaluation_at_utc_ms']!,
          _evaluationAtUtcMsMeta,
        ),
      );
    }
    if (data.containsKey('outcome_code')) {
      context.handle(
        _outcomeCodeMeta,
        outcomeCode.isAcceptableOrUnknown(
          data['outcome_code']!,
          _outcomeCodeMeta,
        ),
      );
    }
    if (data.containsKey('reason_code')) {
      context.handle(
        _reasonCodeMeta,
        reasonCode.isAcceptableOrUnknown(data['reason_code']!, _reasonCodeMeta),
      );
    }
    if (data.containsKey('opportunity_expired')) {
      context.handle(
        _opportunityExpiredMeta,
        opportunityExpired.isAcceptableOrUnknown(
          data['opportunity_expired']!,
          _opportunityExpiredMeta,
        ),
      );
    }
    if (data.containsKey('attempt_reservation_status')) {
      context.handle(
        _attemptReservationStatusMeta,
        attemptReservationStatus.isAcceptableOrUnknown(
          data['attempt_reservation_status']!,
          _attemptReservationStatusMeta,
        ),
      );
    }
    if (data.containsKey('attempt_count')) {
      context.handle(
        _attemptCountMeta,
        attemptCount.isAcceptableOrUnknown(
          data['attempt_count']!,
          _attemptCountMeta,
        ),
      );
    }
    if (data.containsKey('eligible_pending_task_count')) {
      context.handle(
        _eligiblePendingTaskCountMeta,
        eligiblePendingTaskCount.isAcceptableOrUnknown(
          data['eligible_pending_task_count']!,
          _eligiblePendingTaskCountMeta,
        ),
      );
    }
    if (data.containsKey('content_provider_id')) {
      context.handle(
        _contentProviderIdMeta,
        contentProviderId.isAcceptableOrUnknown(
          data['content_provider_id']!,
          _contentProviderIdMeta,
        ),
      );
    }
    if (data.containsKey('content_category')) {
      context.handle(
        _contentCategoryMeta,
        contentCategory.isAcceptableOrUnknown(
          data['content_category']!,
          _contentCategoryMeta,
        ),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('error_type')) {
      context.handle(
        _errorTypeMeta,
        errorType.isAcceptableOrUnknown(data['error_type']!, _errorTypeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {eventId};
  @override
  ReminderExecutionEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderExecutionEvent(
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_id'],
      )!,
      executionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}execution_id'],
      ),
      opportunityKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}opportunity_key'],
      )!,
      eventType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_type'],
      )!,
      occurredAtUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}occurred_at_utc_ms'],
      )!,
      localDateKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_date_key'],
      ),
      windowId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}window_id'],
      ),
      scheduledStartUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scheduled_start_utc_ms'],
      ),
      originalExpiryUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}original_expiry_utc_ms'],
      ),
      catchUpUntilUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}catch_up_until_utc_ms'],
      ),
      evaluationAtUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}evaluation_at_utc_ms'],
      ),
      outcomeCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outcome_code'],
      ),
      reasonCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason_code'],
      ),
      opportunityExpired: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}opportunity_expired'],
      ),
      attemptReservationStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attempt_reservation_status'],
      ),
      attemptCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempt_count'],
      ),
      eligiblePendingTaskCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}eligible_pending_task_count'],
      ),
      contentProviderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_provider_id'],
      ),
      contentCategory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_category'],
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
      errorType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_type'],
      ),
    );
  }

  @override
  $ReminderExecutionEventsTable createAlias(String alias) {
    return $ReminderExecutionEventsTable(attachedDatabase, alias);
  }
}

class ReminderExecutionEvent extends DataClass
    implements Insertable<ReminderExecutionEvent> {
  final String eventId;
  final String? executionId;
  final String opportunityKey;
  final String eventType;
  final int occurredAtUtcMs;
  final String? localDateKey;
  final String? windowId;
  final int? scheduledStartUtcMs;
  final int? originalExpiryUtcMs;
  final int? catchUpUntilUtcMs;
  final int? evaluationAtUtcMs;
  final String? outcomeCode;
  final String? reasonCode;
  final bool? opportunityExpired;
  final String? attemptReservationStatus;
  final int? attemptCount;
  final int? eligiblePendingTaskCount;
  final String? contentProviderId;
  final String? contentCategory;
  final int? durationMs;
  final String? errorType;
  const ReminderExecutionEvent({
    required this.eventId,
    this.executionId,
    required this.opportunityKey,
    required this.eventType,
    required this.occurredAtUtcMs,
    this.localDateKey,
    this.windowId,
    this.scheduledStartUtcMs,
    this.originalExpiryUtcMs,
    this.catchUpUntilUtcMs,
    this.evaluationAtUtcMs,
    this.outcomeCode,
    this.reasonCode,
    this.opportunityExpired,
    this.attemptReservationStatus,
    this.attemptCount,
    this.eligiblePendingTaskCount,
    this.contentProviderId,
    this.contentCategory,
    this.durationMs,
    this.errorType,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['event_id'] = Variable<String>(eventId);
    if (!nullToAbsent || executionId != null) {
      map['execution_id'] = Variable<String>(executionId);
    }
    map['opportunity_key'] = Variable<String>(opportunityKey);
    map['event_type'] = Variable<String>(eventType);
    map['occurred_at_utc_ms'] = Variable<int>(occurredAtUtcMs);
    if (!nullToAbsent || localDateKey != null) {
      map['local_date_key'] = Variable<String>(localDateKey);
    }
    if (!nullToAbsent || windowId != null) {
      map['window_id'] = Variable<String>(windowId);
    }
    if (!nullToAbsent || scheduledStartUtcMs != null) {
      map['scheduled_start_utc_ms'] = Variable<int>(scheduledStartUtcMs);
    }
    if (!nullToAbsent || originalExpiryUtcMs != null) {
      map['original_expiry_utc_ms'] = Variable<int>(originalExpiryUtcMs);
    }
    if (!nullToAbsent || catchUpUntilUtcMs != null) {
      map['catch_up_until_utc_ms'] = Variable<int>(catchUpUntilUtcMs);
    }
    if (!nullToAbsent || evaluationAtUtcMs != null) {
      map['evaluation_at_utc_ms'] = Variable<int>(evaluationAtUtcMs);
    }
    if (!nullToAbsent || outcomeCode != null) {
      map['outcome_code'] = Variable<String>(outcomeCode);
    }
    if (!nullToAbsent || reasonCode != null) {
      map['reason_code'] = Variable<String>(reasonCode);
    }
    if (!nullToAbsent || opportunityExpired != null) {
      map['opportunity_expired'] = Variable<bool>(opportunityExpired);
    }
    if (!nullToAbsent || attemptReservationStatus != null) {
      map['attempt_reservation_status'] = Variable<String>(
        attemptReservationStatus,
      );
    }
    if (!nullToAbsent || attemptCount != null) {
      map['attempt_count'] = Variable<int>(attemptCount);
    }
    if (!nullToAbsent || eligiblePendingTaskCount != null) {
      map['eligible_pending_task_count'] = Variable<int>(
        eligiblePendingTaskCount,
      );
    }
    if (!nullToAbsent || contentProviderId != null) {
      map['content_provider_id'] = Variable<String>(contentProviderId);
    }
    if (!nullToAbsent || contentCategory != null) {
      map['content_category'] = Variable<String>(contentCategory);
    }
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    if (!nullToAbsent || errorType != null) {
      map['error_type'] = Variable<String>(errorType);
    }
    return map;
  }

  ReminderExecutionEventsCompanion toCompanion(bool nullToAbsent) {
    return ReminderExecutionEventsCompanion(
      eventId: Value(eventId),
      executionId: executionId == null && nullToAbsent
          ? const Value.absent()
          : Value(executionId),
      opportunityKey: Value(opportunityKey),
      eventType: Value(eventType),
      occurredAtUtcMs: Value(occurredAtUtcMs),
      localDateKey: localDateKey == null && nullToAbsent
          ? const Value.absent()
          : Value(localDateKey),
      windowId: windowId == null && nullToAbsent
          ? const Value.absent()
          : Value(windowId),
      scheduledStartUtcMs: scheduledStartUtcMs == null && nullToAbsent
          ? const Value.absent()
          : Value(scheduledStartUtcMs),
      originalExpiryUtcMs: originalExpiryUtcMs == null && nullToAbsent
          ? const Value.absent()
          : Value(originalExpiryUtcMs),
      catchUpUntilUtcMs: catchUpUntilUtcMs == null && nullToAbsent
          ? const Value.absent()
          : Value(catchUpUntilUtcMs),
      evaluationAtUtcMs: evaluationAtUtcMs == null && nullToAbsent
          ? const Value.absent()
          : Value(evaluationAtUtcMs),
      outcomeCode: outcomeCode == null && nullToAbsent
          ? const Value.absent()
          : Value(outcomeCode),
      reasonCode: reasonCode == null && nullToAbsent
          ? const Value.absent()
          : Value(reasonCode),
      opportunityExpired: opportunityExpired == null && nullToAbsent
          ? const Value.absent()
          : Value(opportunityExpired),
      attemptReservationStatus: attemptReservationStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(attemptReservationStatus),
      attemptCount: attemptCount == null && nullToAbsent
          ? const Value.absent()
          : Value(attemptCount),
      eligiblePendingTaskCount: eligiblePendingTaskCount == null && nullToAbsent
          ? const Value.absent()
          : Value(eligiblePendingTaskCount),
      contentProviderId: contentProviderId == null && nullToAbsent
          ? const Value.absent()
          : Value(contentProviderId),
      contentCategory: contentCategory == null && nullToAbsent
          ? const Value.absent()
          : Value(contentCategory),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
      errorType: errorType == null && nullToAbsent
          ? const Value.absent()
          : Value(errorType),
    );
  }

  factory ReminderExecutionEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderExecutionEvent(
      eventId: serializer.fromJson<String>(json['eventId']),
      executionId: serializer.fromJson<String?>(json['executionId']),
      opportunityKey: serializer.fromJson<String>(json['opportunityKey']),
      eventType: serializer.fromJson<String>(json['eventType']),
      occurredAtUtcMs: serializer.fromJson<int>(json['occurredAtUtcMs']),
      localDateKey: serializer.fromJson<String?>(json['localDateKey']),
      windowId: serializer.fromJson<String?>(json['windowId']),
      scheduledStartUtcMs: serializer.fromJson<int?>(
        json['scheduledStartUtcMs'],
      ),
      originalExpiryUtcMs: serializer.fromJson<int?>(
        json['originalExpiryUtcMs'],
      ),
      catchUpUntilUtcMs: serializer.fromJson<int?>(json['catchUpUntilUtcMs']),
      evaluationAtUtcMs: serializer.fromJson<int?>(json['evaluationAtUtcMs']),
      outcomeCode: serializer.fromJson<String?>(json['outcomeCode']),
      reasonCode: serializer.fromJson<String?>(json['reasonCode']),
      opportunityExpired: serializer.fromJson<bool?>(
        json['opportunityExpired'],
      ),
      attemptReservationStatus: serializer.fromJson<String?>(
        json['attemptReservationStatus'],
      ),
      attemptCount: serializer.fromJson<int?>(json['attemptCount']),
      eligiblePendingTaskCount: serializer.fromJson<int?>(
        json['eligiblePendingTaskCount'],
      ),
      contentProviderId: serializer.fromJson<String?>(
        json['contentProviderId'],
      ),
      contentCategory: serializer.fromJson<String?>(json['contentCategory']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
      errorType: serializer.fromJson<String?>(json['errorType']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'eventId': serializer.toJson<String>(eventId),
      'executionId': serializer.toJson<String?>(executionId),
      'opportunityKey': serializer.toJson<String>(opportunityKey),
      'eventType': serializer.toJson<String>(eventType),
      'occurredAtUtcMs': serializer.toJson<int>(occurredAtUtcMs),
      'localDateKey': serializer.toJson<String?>(localDateKey),
      'windowId': serializer.toJson<String?>(windowId),
      'scheduledStartUtcMs': serializer.toJson<int?>(scheduledStartUtcMs),
      'originalExpiryUtcMs': serializer.toJson<int?>(originalExpiryUtcMs),
      'catchUpUntilUtcMs': serializer.toJson<int?>(catchUpUntilUtcMs),
      'evaluationAtUtcMs': serializer.toJson<int?>(evaluationAtUtcMs),
      'outcomeCode': serializer.toJson<String?>(outcomeCode),
      'reasonCode': serializer.toJson<String?>(reasonCode),
      'opportunityExpired': serializer.toJson<bool?>(opportunityExpired),
      'attemptReservationStatus': serializer.toJson<String?>(
        attemptReservationStatus,
      ),
      'attemptCount': serializer.toJson<int?>(attemptCount),
      'eligiblePendingTaskCount': serializer.toJson<int?>(
        eligiblePendingTaskCount,
      ),
      'contentProviderId': serializer.toJson<String?>(contentProviderId),
      'contentCategory': serializer.toJson<String?>(contentCategory),
      'durationMs': serializer.toJson<int?>(durationMs),
      'errorType': serializer.toJson<String?>(errorType),
    };
  }

  ReminderExecutionEvent copyWith({
    String? eventId,
    Value<String?> executionId = const Value.absent(),
    String? opportunityKey,
    String? eventType,
    int? occurredAtUtcMs,
    Value<String?> localDateKey = const Value.absent(),
    Value<String?> windowId = const Value.absent(),
    Value<int?> scheduledStartUtcMs = const Value.absent(),
    Value<int?> originalExpiryUtcMs = const Value.absent(),
    Value<int?> catchUpUntilUtcMs = const Value.absent(),
    Value<int?> evaluationAtUtcMs = const Value.absent(),
    Value<String?> outcomeCode = const Value.absent(),
    Value<String?> reasonCode = const Value.absent(),
    Value<bool?> opportunityExpired = const Value.absent(),
    Value<String?> attemptReservationStatus = const Value.absent(),
    Value<int?> attemptCount = const Value.absent(),
    Value<int?> eligiblePendingTaskCount = const Value.absent(),
    Value<String?> contentProviderId = const Value.absent(),
    Value<String?> contentCategory = const Value.absent(),
    Value<int?> durationMs = const Value.absent(),
    Value<String?> errorType = const Value.absent(),
  }) => ReminderExecutionEvent(
    eventId: eventId ?? this.eventId,
    executionId: executionId.present ? executionId.value : this.executionId,
    opportunityKey: opportunityKey ?? this.opportunityKey,
    eventType: eventType ?? this.eventType,
    occurredAtUtcMs: occurredAtUtcMs ?? this.occurredAtUtcMs,
    localDateKey: localDateKey.present ? localDateKey.value : this.localDateKey,
    windowId: windowId.present ? windowId.value : this.windowId,
    scheduledStartUtcMs: scheduledStartUtcMs.present
        ? scheduledStartUtcMs.value
        : this.scheduledStartUtcMs,
    originalExpiryUtcMs: originalExpiryUtcMs.present
        ? originalExpiryUtcMs.value
        : this.originalExpiryUtcMs,
    catchUpUntilUtcMs: catchUpUntilUtcMs.present
        ? catchUpUntilUtcMs.value
        : this.catchUpUntilUtcMs,
    evaluationAtUtcMs: evaluationAtUtcMs.present
        ? evaluationAtUtcMs.value
        : this.evaluationAtUtcMs,
    outcomeCode: outcomeCode.present ? outcomeCode.value : this.outcomeCode,
    reasonCode: reasonCode.present ? reasonCode.value : this.reasonCode,
    opportunityExpired: opportunityExpired.present
        ? opportunityExpired.value
        : this.opportunityExpired,
    attemptReservationStatus: attemptReservationStatus.present
        ? attemptReservationStatus.value
        : this.attemptReservationStatus,
    attemptCount: attemptCount.present ? attemptCount.value : this.attemptCount,
    eligiblePendingTaskCount: eligiblePendingTaskCount.present
        ? eligiblePendingTaskCount.value
        : this.eligiblePendingTaskCount,
    contentProviderId: contentProviderId.present
        ? contentProviderId.value
        : this.contentProviderId,
    contentCategory: contentCategory.present
        ? contentCategory.value
        : this.contentCategory,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
    errorType: errorType.present ? errorType.value : this.errorType,
  );
  ReminderExecutionEvent copyWithCompanion(
    ReminderExecutionEventsCompanion data,
  ) {
    return ReminderExecutionEvent(
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      executionId: data.executionId.present
          ? data.executionId.value
          : this.executionId,
      opportunityKey: data.opportunityKey.present
          ? data.opportunityKey.value
          : this.opportunityKey,
      eventType: data.eventType.present ? data.eventType.value : this.eventType,
      occurredAtUtcMs: data.occurredAtUtcMs.present
          ? data.occurredAtUtcMs.value
          : this.occurredAtUtcMs,
      localDateKey: data.localDateKey.present
          ? data.localDateKey.value
          : this.localDateKey,
      windowId: data.windowId.present ? data.windowId.value : this.windowId,
      scheduledStartUtcMs: data.scheduledStartUtcMs.present
          ? data.scheduledStartUtcMs.value
          : this.scheduledStartUtcMs,
      originalExpiryUtcMs: data.originalExpiryUtcMs.present
          ? data.originalExpiryUtcMs.value
          : this.originalExpiryUtcMs,
      catchUpUntilUtcMs: data.catchUpUntilUtcMs.present
          ? data.catchUpUntilUtcMs.value
          : this.catchUpUntilUtcMs,
      evaluationAtUtcMs: data.evaluationAtUtcMs.present
          ? data.evaluationAtUtcMs.value
          : this.evaluationAtUtcMs,
      outcomeCode: data.outcomeCode.present
          ? data.outcomeCode.value
          : this.outcomeCode,
      reasonCode: data.reasonCode.present
          ? data.reasonCode.value
          : this.reasonCode,
      opportunityExpired: data.opportunityExpired.present
          ? data.opportunityExpired.value
          : this.opportunityExpired,
      attemptReservationStatus: data.attemptReservationStatus.present
          ? data.attemptReservationStatus.value
          : this.attemptReservationStatus,
      attemptCount: data.attemptCount.present
          ? data.attemptCount.value
          : this.attemptCount,
      eligiblePendingTaskCount: data.eligiblePendingTaskCount.present
          ? data.eligiblePendingTaskCount.value
          : this.eligiblePendingTaskCount,
      contentProviderId: data.contentProviderId.present
          ? data.contentProviderId.value
          : this.contentProviderId,
      contentCategory: data.contentCategory.present
          ? data.contentCategory.value
          : this.contentCategory,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      errorType: data.errorType.present ? data.errorType.value : this.errorType,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderExecutionEvent(')
          ..write('eventId: $eventId, ')
          ..write('executionId: $executionId, ')
          ..write('opportunityKey: $opportunityKey, ')
          ..write('eventType: $eventType, ')
          ..write('occurredAtUtcMs: $occurredAtUtcMs, ')
          ..write('localDateKey: $localDateKey, ')
          ..write('windowId: $windowId, ')
          ..write('scheduledStartUtcMs: $scheduledStartUtcMs, ')
          ..write('originalExpiryUtcMs: $originalExpiryUtcMs, ')
          ..write('catchUpUntilUtcMs: $catchUpUntilUtcMs, ')
          ..write('evaluationAtUtcMs: $evaluationAtUtcMs, ')
          ..write('outcomeCode: $outcomeCode, ')
          ..write('reasonCode: $reasonCode, ')
          ..write('opportunityExpired: $opportunityExpired, ')
          ..write('attemptReservationStatus: $attemptReservationStatus, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('eligiblePendingTaskCount: $eligiblePendingTaskCount, ')
          ..write('contentProviderId: $contentProviderId, ')
          ..write('contentCategory: $contentCategory, ')
          ..write('durationMs: $durationMs, ')
          ..write('errorType: $errorType')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    eventId,
    executionId,
    opportunityKey,
    eventType,
    occurredAtUtcMs,
    localDateKey,
    windowId,
    scheduledStartUtcMs,
    originalExpiryUtcMs,
    catchUpUntilUtcMs,
    evaluationAtUtcMs,
    outcomeCode,
    reasonCode,
    opportunityExpired,
    attemptReservationStatus,
    attemptCount,
    eligiblePendingTaskCount,
    contentProviderId,
    contentCategory,
    durationMs,
    errorType,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderExecutionEvent &&
          other.eventId == this.eventId &&
          other.executionId == this.executionId &&
          other.opportunityKey == this.opportunityKey &&
          other.eventType == this.eventType &&
          other.occurredAtUtcMs == this.occurredAtUtcMs &&
          other.localDateKey == this.localDateKey &&
          other.windowId == this.windowId &&
          other.scheduledStartUtcMs == this.scheduledStartUtcMs &&
          other.originalExpiryUtcMs == this.originalExpiryUtcMs &&
          other.catchUpUntilUtcMs == this.catchUpUntilUtcMs &&
          other.evaluationAtUtcMs == this.evaluationAtUtcMs &&
          other.outcomeCode == this.outcomeCode &&
          other.reasonCode == this.reasonCode &&
          other.opportunityExpired == this.opportunityExpired &&
          other.attemptReservationStatus == this.attemptReservationStatus &&
          other.attemptCount == this.attemptCount &&
          other.eligiblePendingTaskCount == this.eligiblePendingTaskCount &&
          other.contentProviderId == this.contentProviderId &&
          other.contentCategory == this.contentCategory &&
          other.durationMs == this.durationMs &&
          other.errorType == this.errorType);
}

class ReminderExecutionEventsCompanion
    extends UpdateCompanion<ReminderExecutionEvent> {
  final Value<String> eventId;
  final Value<String?> executionId;
  final Value<String> opportunityKey;
  final Value<String> eventType;
  final Value<int> occurredAtUtcMs;
  final Value<String?> localDateKey;
  final Value<String?> windowId;
  final Value<int?> scheduledStartUtcMs;
  final Value<int?> originalExpiryUtcMs;
  final Value<int?> catchUpUntilUtcMs;
  final Value<int?> evaluationAtUtcMs;
  final Value<String?> outcomeCode;
  final Value<String?> reasonCode;
  final Value<bool?> opportunityExpired;
  final Value<String?> attemptReservationStatus;
  final Value<int?> attemptCount;
  final Value<int?> eligiblePendingTaskCount;
  final Value<String?> contentProviderId;
  final Value<String?> contentCategory;
  final Value<int?> durationMs;
  final Value<String?> errorType;
  final Value<int> rowid;
  const ReminderExecutionEventsCompanion({
    this.eventId = const Value.absent(),
    this.executionId = const Value.absent(),
    this.opportunityKey = const Value.absent(),
    this.eventType = const Value.absent(),
    this.occurredAtUtcMs = const Value.absent(),
    this.localDateKey = const Value.absent(),
    this.windowId = const Value.absent(),
    this.scheduledStartUtcMs = const Value.absent(),
    this.originalExpiryUtcMs = const Value.absent(),
    this.catchUpUntilUtcMs = const Value.absent(),
    this.evaluationAtUtcMs = const Value.absent(),
    this.outcomeCode = const Value.absent(),
    this.reasonCode = const Value.absent(),
    this.opportunityExpired = const Value.absent(),
    this.attemptReservationStatus = const Value.absent(),
    this.attemptCount = const Value.absent(),
    this.eligiblePendingTaskCount = const Value.absent(),
    this.contentProviderId = const Value.absent(),
    this.contentCategory = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.errorType = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReminderExecutionEventsCompanion.insert({
    required String eventId,
    this.executionId = const Value.absent(),
    required String opportunityKey,
    required String eventType,
    required int occurredAtUtcMs,
    this.localDateKey = const Value.absent(),
    this.windowId = const Value.absent(),
    this.scheduledStartUtcMs = const Value.absent(),
    this.originalExpiryUtcMs = const Value.absent(),
    this.catchUpUntilUtcMs = const Value.absent(),
    this.evaluationAtUtcMs = const Value.absent(),
    this.outcomeCode = const Value.absent(),
    this.reasonCode = const Value.absent(),
    this.opportunityExpired = const Value.absent(),
    this.attemptReservationStatus = const Value.absent(),
    this.attemptCount = const Value.absent(),
    this.eligiblePendingTaskCount = const Value.absent(),
    this.contentProviderId = const Value.absent(),
    this.contentCategory = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.errorType = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : eventId = Value(eventId),
       opportunityKey = Value(opportunityKey),
       eventType = Value(eventType),
       occurredAtUtcMs = Value(occurredAtUtcMs);
  static Insertable<ReminderExecutionEvent> custom({
    Expression<String>? eventId,
    Expression<String>? executionId,
    Expression<String>? opportunityKey,
    Expression<String>? eventType,
    Expression<int>? occurredAtUtcMs,
    Expression<String>? localDateKey,
    Expression<String>? windowId,
    Expression<int>? scheduledStartUtcMs,
    Expression<int>? originalExpiryUtcMs,
    Expression<int>? catchUpUntilUtcMs,
    Expression<int>? evaluationAtUtcMs,
    Expression<String>? outcomeCode,
    Expression<String>? reasonCode,
    Expression<bool>? opportunityExpired,
    Expression<String>? attemptReservationStatus,
    Expression<int>? attemptCount,
    Expression<int>? eligiblePendingTaskCount,
    Expression<String>? contentProviderId,
    Expression<String>? contentCategory,
    Expression<int>? durationMs,
    Expression<String>? errorType,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (eventId != null) 'event_id': eventId,
      if (executionId != null) 'execution_id': executionId,
      if (opportunityKey != null) 'opportunity_key': opportunityKey,
      if (eventType != null) 'event_type': eventType,
      if (occurredAtUtcMs != null) 'occurred_at_utc_ms': occurredAtUtcMs,
      if (localDateKey != null) 'local_date_key': localDateKey,
      if (windowId != null) 'window_id': windowId,
      if (scheduledStartUtcMs != null)
        'scheduled_start_utc_ms': scheduledStartUtcMs,
      if (originalExpiryUtcMs != null)
        'original_expiry_utc_ms': originalExpiryUtcMs,
      if (catchUpUntilUtcMs != null) 'catch_up_until_utc_ms': catchUpUntilUtcMs,
      if (evaluationAtUtcMs != null) 'evaluation_at_utc_ms': evaluationAtUtcMs,
      if (outcomeCode != null) 'outcome_code': outcomeCode,
      if (reasonCode != null) 'reason_code': reasonCode,
      if (opportunityExpired != null) 'opportunity_expired': opportunityExpired,
      if (attemptReservationStatus != null)
        'attempt_reservation_status': attemptReservationStatus,
      if (attemptCount != null) 'attempt_count': attemptCount,
      if (eligiblePendingTaskCount != null)
        'eligible_pending_task_count': eligiblePendingTaskCount,
      if (contentProviderId != null) 'content_provider_id': contentProviderId,
      if (contentCategory != null) 'content_category': contentCategory,
      if (durationMs != null) 'duration_ms': durationMs,
      if (errorType != null) 'error_type': errorType,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReminderExecutionEventsCompanion copyWith({
    Value<String>? eventId,
    Value<String?>? executionId,
    Value<String>? opportunityKey,
    Value<String>? eventType,
    Value<int>? occurredAtUtcMs,
    Value<String?>? localDateKey,
    Value<String?>? windowId,
    Value<int?>? scheduledStartUtcMs,
    Value<int?>? originalExpiryUtcMs,
    Value<int?>? catchUpUntilUtcMs,
    Value<int?>? evaluationAtUtcMs,
    Value<String?>? outcomeCode,
    Value<String?>? reasonCode,
    Value<bool?>? opportunityExpired,
    Value<String?>? attemptReservationStatus,
    Value<int?>? attemptCount,
    Value<int?>? eligiblePendingTaskCount,
    Value<String?>? contentProviderId,
    Value<String?>? contentCategory,
    Value<int?>? durationMs,
    Value<String?>? errorType,
    Value<int>? rowid,
  }) {
    return ReminderExecutionEventsCompanion(
      eventId: eventId ?? this.eventId,
      executionId: executionId ?? this.executionId,
      opportunityKey: opportunityKey ?? this.opportunityKey,
      eventType: eventType ?? this.eventType,
      occurredAtUtcMs: occurredAtUtcMs ?? this.occurredAtUtcMs,
      localDateKey: localDateKey ?? this.localDateKey,
      windowId: windowId ?? this.windowId,
      scheduledStartUtcMs: scheduledStartUtcMs ?? this.scheduledStartUtcMs,
      originalExpiryUtcMs: originalExpiryUtcMs ?? this.originalExpiryUtcMs,
      catchUpUntilUtcMs: catchUpUntilUtcMs ?? this.catchUpUntilUtcMs,
      evaluationAtUtcMs: evaluationAtUtcMs ?? this.evaluationAtUtcMs,
      outcomeCode: outcomeCode ?? this.outcomeCode,
      reasonCode: reasonCode ?? this.reasonCode,
      opportunityExpired: opportunityExpired ?? this.opportunityExpired,
      attemptReservationStatus:
          attemptReservationStatus ?? this.attemptReservationStatus,
      attemptCount: attemptCount ?? this.attemptCount,
      eligiblePendingTaskCount:
          eligiblePendingTaskCount ?? this.eligiblePendingTaskCount,
      contentProviderId: contentProviderId ?? this.contentProviderId,
      contentCategory: contentCategory ?? this.contentCategory,
      durationMs: durationMs ?? this.durationMs,
      errorType: errorType ?? this.errorType,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (eventId.present) {
      map['event_id'] = Variable<String>(eventId.value);
    }
    if (executionId.present) {
      map['execution_id'] = Variable<String>(executionId.value);
    }
    if (opportunityKey.present) {
      map['opportunity_key'] = Variable<String>(opportunityKey.value);
    }
    if (eventType.present) {
      map['event_type'] = Variable<String>(eventType.value);
    }
    if (occurredAtUtcMs.present) {
      map['occurred_at_utc_ms'] = Variable<int>(occurredAtUtcMs.value);
    }
    if (localDateKey.present) {
      map['local_date_key'] = Variable<String>(localDateKey.value);
    }
    if (windowId.present) {
      map['window_id'] = Variable<String>(windowId.value);
    }
    if (scheduledStartUtcMs.present) {
      map['scheduled_start_utc_ms'] = Variable<int>(scheduledStartUtcMs.value);
    }
    if (originalExpiryUtcMs.present) {
      map['original_expiry_utc_ms'] = Variable<int>(originalExpiryUtcMs.value);
    }
    if (catchUpUntilUtcMs.present) {
      map['catch_up_until_utc_ms'] = Variable<int>(catchUpUntilUtcMs.value);
    }
    if (evaluationAtUtcMs.present) {
      map['evaluation_at_utc_ms'] = Variable<int>(evaluationAtUtcMs.value);
    }
    if (outcomeCode.present) {
      map['outcome_code'] = Variable<String>(outcomeCode.value);
    }
    if (reasonCode.present) {
      map['reason_code'] = Variable<String>(reasonCode.value);
    }
    if (opportunityExpired.present) {
      map['opportunity_expired'] = Variable<bool>(opportunityExpired.value);
    }
    if (attemptReservationStatus.present) {
      map['attempt_reservation_status'] = Variable<String>(
        attemptReservationStatus.value,
      );
    }
    if (attemptCount.present) {
      map['attempt_count'] = Variable<int>(attemptCount.value);
    }
    if (eligiblePendingTaskCount.present) {
      map['eligible_pending_task_count'] = Variable<int>(
        eligiblePendingTaskCount.value,
      );
    }
    if (contentProviderId.present) {
      map['content_provider_id'] = Variable<String>(contentProviderId.value);
    }
    if (contentCategory.present) {
      map['content_category'] = Variable<String>(contentCategory.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (errorType.present) {
      map['error_type'] = Variable<String>(errorType.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderExecutionEventsCompanion(')
          ..write('eventId: $eventId, ')
          ..write('executionId: $executionId, ')
          ..write('opportunityKey: $opportunityKey, ')
          ..write('eventType: $eventType, ')
          ..write('occurredAtUtcMs: $occurredAtUtcMs, ')
          ..write('localDateKey: $localDateKey, ')
          ..write('windowId: $windowId, ')
          ..write('scheduledStartUtcMs: $scheduledStartUtcMs, ')
          ..write('originalExpiryUtcMs: $originalExpiryUtcMs, ')
          ..write('catchUpUntilUtcMs: $catchUpUntilUtcMs, ')
          ..write('evaluationAtUtcMs: $evaluationAtUtcMs, ')
          ..write('outcomeCode: $outcomeCode, ')
          ..write('reasonCode: $reasonCode, ')
          ..write('opportunityExpired: $opportunityExpired, ')
          ..write('attemptReservationStatus: $attemptReservationStatus, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('eligiblePendingTaskCount: $eligiblePendingTaskCount, ')
          ..write('contentProviderId: $contentProviderId, ')
          ..write('contentCategory: $contentCategory, ')
          ..write('durationMs: $durationMs, ')
          ..write('errorType: $errorType, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $GoalsTable goals = $GoalsTable(this);
  late final $TasksTable tasks = $TasksTable(this);
  late final $GoalHistoryEventsTable goalHistoryEvents =
      $GoalHistoryEventsTable(this);
  late final $TaskHistoryEventsTable taskHistoryEvents =
      $TaskHistoryEventsTable(this);
  late final $ReminderPreferencesTable reminderPreferences =
      $ReminderPreferencesTable(this);
  late final $ReminderWindowPreferencesTable reminderWindowPreferences =
      $ReminderWindowPreferencesTable(this);
  late final $ReminderCheckInRecordsTable reminderCheckInRecords =
      $ReminderCheckInRecordsTable(this);
  late final $ReminderWorkAttemptsTable reminderWorkAttempts =
      $ReminderWorkAttemptsTable(this);
  late final $ReminderExecutionEventsTable reminderExecutionEvents =
      $ReminderExecutionEventsTable(this);
  late final Index idxTasksGoalId = Index(
    'idx_tasks_goal_id',
    'CREATE INDEX idx_tasks_goal_id ON tasks (goal_id)',
  );
  late final Index idxGoalHistoryEventsGoalId = Index(
    'idx_goal_history_events_goal_id',
    'CREATE INDEX idx_goal_history_events_goal_id ON goal_history_events (goal_id)',
  );
  late final Index idxGoalHistoryEventsOccurredAt = Index(
    'idx_goal_history_events_occurred_at',
    'CREATE INDEX idx_goal_history_events_occurred_at ON goal_history_events (occurred_at)',
  );
  late final Index idxTaskHistoryEventsTaskId = Index(
    'idx_task_history_events_task_id',
    'CREATE INDEX idx_task_history_events_task_id ON task_history_events (task_id)',
  );
  late final Index idxTaskHistoryEventsOccurredAt = Index(
    'idx_task_history_events_occurred_at',
    'CREATE INDEX idx_task_history_events_occurred_at ON task_history_events (occurred_at)',
  );
  late final Index idxReminderCheckInRecordsState = Index(
    'idx_reminder_check_in_records_state',
    'CREATE INDEX idx_reminder_check_in_records_state ON reminder_check_in_records (state)',
  );
  late final Index idxReminderExecutionEventsOpportunity = Index(
    'idx_reminder_execution_events_opportunity',
    'CREATE INDEX idx_reminder_execution_events_opportunity ON reminder_execution_events (opportunity_key, occurred_at_utc_ms)',
  );
  late final Index idxReminderExecutionEventsOccurredAt = Index(
    'idx_reminder_execution_events_occurred_at',
    'CREATE INDEX idx_reminder_execution_events_occurred_at ON reminder_execution_events (occurred_at_utc_ms)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    goals,
    tasks,
    goalHistoryEvents,
    taskHistoryEvents,
    reminderPreferences,
    reminderWindowPreferences,
    reminderCheckInRecords,
    reminderWorkAttempts,
    reminderExecutionEvents,
    idxTasksGoalId,
    idxGoalHistoryEventsGoalId,
    idxGoalHistoryEventsOccurredAt,
    idxTaskHistoryEventsTaskId,
    idxTaskHistoryEventsOccurredAt,
    idxReminderCheckInRecordsState,
    idxReminderExecutionEventsOpportunity,
    idxReminderExecutionEventsOccurredAt,
  ];
}

typedef $$GoalsTableCreateCompanionBuilder =
    GoalsCompanion Function({
      required String id,
      required String title,
      Value<String?> description,
      Value<DateTime?> targetDate,
      Value<GoalStatus> status,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> completedAt,
      Value<DateTime?> archivedAt,
      Value<int> rowid,
    });
typedef $$GoalsTableUpdateCompanionBuilder =
    GoalsCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String?> description,
      Value<DateTime?> targetDate,
      Value<GoalStatus> status,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> completedAt,
      Value<DateTime?> archivedAt,
      Value<int> rowid,
    });

final class $$GoalsTableReferences
    extends BaseReferences<_$AppDatabase, $GoalsTable, Goal> {
  $$GoalsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TasksTable, List<Task>> _tasksRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.tasks,
    aliasName: $_aliasNameGenerator(db.goals.id, db.tasks.goalId),
  );

  $$TasksTableProcessedTableManager get tasksRefs {
    final manager = $$TasksTableTableManager(
      $_db,
      $_db.tasks,
    ).filter((f) => f.goalId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_tasksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$GoalHistoryEventsTable, List<GoalHistoryEvent>>
  _goalHistoryEventsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.goalHistoryEvents,
        aliasName: $_aliasNameGenerator(
          db.goals.id,
          db.goalHistoryEvents.goalId,
        ),
      );

  $$GoalHistoryEventsTableProcessedTableManager get goalHistoryEventsRefs {
    final manager = $$GoalHistoryEventsTableTableManager(
      $_db,
      $_db.goalHistoryEvents,
    ).filter((f) => f.goalId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _goalHistoryEventsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$GoalsTableFilterComposer extends Composer<_$AppDatabase, $GoalsTable> {
  $$GoalsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get targetDate => $composableBuilder(
    column: $table.targetDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<GoalStatus, GoalStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> tasksRefs(
    Expression<bool> Function($$TasksTableFilterComposer f) f,
  ) {
    final $$TasksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tasks,
      getReferencedColumn: (t) => t.goalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TasksTableFilterComposer(
            $db: $db,
            $table: $db.tasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> goalHistoryEventsRefs(
    Expression<bool> Function($$GoalHistoryEventsTableFilterComposer f) f,
  ) {
    final $$GoalHistoryEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.goalHistoryEvents,
      getReferencedColumn: (t) => t.goalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalHistoryEventsTableFilterComposer(
            $db: $db,
            $table: $db.goalHistoryEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GoalsTableOrderingComposer
    extends Composer<_$AppDatabase, $GoalsTable> {
  $$GoalsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get targetDate => $composableBuilder(
    column: $table.targetDate,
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

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GoalsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GoalsTable> {
  $$GoalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get targetDate => $composableBuilder(
    column: $table.targetDate,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<GoalStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => column,
  );

  Expression<T> tasksRefs<T extends Object>(
    Expression<T> Function($$TasksTableAnnotationComposer a) f,
  ) {
    final $$TasksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tasks,
      getReferencedColumn: (t) => t.goalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TasksTableAnnotationComposer(
            $db: $db,
            $table: $db.tasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> goalHistoryEventsRefs<T extends Object>(
    Expression<T> Function($$GoalHistoryEventsTableAnnotationComposer a) f,
  ) {
    final $$GoalHistoryEventsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.goalHistoryEvents,
          getReferencedColumn: (t) => t.goalId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$GoalHistoryEventsTableAnnotationComposer(
                $db: $db,
                $table: $db.goalHistoryEvents,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$GoalsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GoalsTable,
          Goal,
          $$GoalsTableFilterComposer,
          $$GoalsTableOrderingComposer,
          $$GoalsTableAnnotationComposer,
          $$GoalsTableCreateCompanionBuilder,
          $$GoalsTableUpdateCompanionBuilder,
          (Goal, $$GoalsTableReferences),
          Goal,
          PrefetchHooks Function({bool tasksRefs, bool goalHistoryEventsRefs})
        > {
  $$GoalsTableTableManager(_$AppDatabase db, $GoalsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GoalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GoalsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GoalsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<DateTime?> targetDate = const Value.absent(),
                Value<GoalStatus> status = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<DateTime?> archivedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GoalsCompanion(
                id: id,
                title: title,
                description: description,
                targetDate: targetDate,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
                completedAt: completedAt,
                archivedAt: archivedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                Value<String?> description = const Value.absent(),
                Value<DateTime?> targetDate = const Value.absent(),
                Value<GoalStatus> status = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> completedAt = const Value.absent(),
                Value<DateTime?> archivedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GoalsCompanion.insert(
                id: id,
                title: title,
                description: description,
                targetDate: targetDate,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
                completedAt: completedAt,
                archivedAt: archivedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$GoalsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback:
              ({tasksRefs = false, goalHistoryEventsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (tasksRefs) db.tasks,
                    if (goalHistoryEventsRefs) db.goalHistoryEvents,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (tasksRefs)
                        await $_getPrefetchedData<Goal, $GoalsTable, Task>(
                          currentTable: table,
                          referencedTable: $$GoalsTableReferences
                              ._tasksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GoalsTableReferences(db, table, p0).tasksRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.goalId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (goalHistoryEventsRefs)
                        await $_getPrefetchedData<
                          Goal,
                          $GoalsTable,
                          GoalHistoryEvent
                        >(
                          currentTable: table,
                          referencedTable: $$GoalsTableReferences
                              ._goalHistoryEventsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GoalsTableReferences(
                                db,
                                table,
                                p0,
                              ).goalHistoryEventsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.goalId == item.id,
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

typedef $$GoalsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GoalsTable,
      Goal,
      $$GoalsTableFilterComposer,
      $$GoalsTableOrderingComposer,
      $$GoalsTableAnnotationComposer,
      $$GoalsTableCreateCompanionBuilder,
      $$GoalsTableUpdateCompanionBuilder,
      (Goal, $$GoalsTableReferences),
      Goal,
      PrefetchHooks Function({bool tasksRefs, bool goalHistoryEventsRefs})
    >;
typedef $$TasksTableCreateCompanionBuilder =
    TasksCompanion Function({
      required String id,
      required String title,
      Value<String?> description,
      Value<TaskStatus> status,
      Value<TaskPriority> priority,
      Value<DateTime?> dueDate,
      Value<DateTime?> plannedDate,
      Value<String?> goalId,
      Value<DateTime?> deletedAt,
      Value<DateTime?> archivedAt,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> completedAt,
      Value<int> rowid,
    });
typedef $$TasksTableUpdateCompanionBuilder =
    TasksCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String?> description,
      Value<TaskStatus> status,
      Value<TaskPriority> priority,
      Value<DateTime?> dueDate,
      Value<DateTime?> plannedDate,
      Value<String?> goalId,
      Value<DateTime?> deletedAt,
      Value<DateTime?> archivedAt,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> completedAt,
      Value<int> rowid,
    });

final class $$TasksTableReferences
    extends BaseReferences<_$AppDatabase, $TasksTable, Task> {
  $$TasksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $GoalsTable _goalIdTable(_$AppDatabase db) =>
      db.goals.createAlias($_aliasNameGenerator(db.tasks.goalId, db.goals.id));

  $$GoalsTableProcessedTableManager? get goalId {
    final $_column = $_itemColumn<String>('goal_id');
    if ($_column == null) return null;
    final manager = $$GoalsTableTableManager(
      $_db,
      $_db.goals,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_goalIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TasksTableFilterComposer extends Composer<_$AppDatabase, $TasksTable> {
  $$TasksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TaskStatus, TaskStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<TaskPriority, TaskPriority, String>
  get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get plannedDate => $composableBuilder(
    column: $table.plannedDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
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

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$GoalsTableFilterComposer get goalId {
    final $$GoalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.goalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableFilterComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TasksTableOrderingComposer
    extends Composer<_$AppDatabase, $TasksTable> {
  $$TasksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get plannedDate => $composableBuilder(
    column: $table.plannedDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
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

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$GoalsTableOrderingComposer get goalId {
    final $$GoalsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.goalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableOrderingComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TasksTableAnnotationComposer
    extends Composer<_$AppDatabase, $TasksTable> {
  $$TasksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<TaskStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TaskPriority, String> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<DateTime> get plannedDate => $composableBuilder(
    column: $table.plannedDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  $$GoalsTableAnnotationComposer get goalId {
    final $$GoalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.goalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableAnnotationComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TasksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TasksTable,
          Task,
          $$TasksTableFilterComposer,
          $$TasksTableOrderingComposer,
          $$TasksTableAnnotationComposer,
          $$TasksTableCreateCompanionBuilder,
          $$TasksTableUpdateCompanionBuilder,
          (Task, $$TasksTableReferences),
          Task,
          PrefetchHooks Function({bool goalId})
        > {
  $$TasksTableTableManager(_$AppDatabase db, $TasksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TasksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TasksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TasksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<TaskStatus> status = const Value.absent(),
                Value<TaskPriority> priority = const Value.absent(),
                Value<DateTime?> dueDate = const Value.absent(),
                Value<DateTime?> plannedDate = const Value.absent(),
                Value<String?> goalId = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<DateTime?> archivedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TasksCompanion(
                id: id,
                title: title,
                description: description,
                status: status,
                priority: priority,
                dueDate: dueDate,
                plannedDate: plannedDate,
                goalId: goalId,
                deletedAt: deletedAt,
                archivedAt: archivedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                completedAt: completedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                Value<String?> description = const Value.absent(),
                Value<TaskStatus> status = const Value.absent(),
                Value<TaskPriority> priority = const Value.absent(),
                Value<DateTime?> dueDate = const Value.absent(),
                Value<DateTime?> plannedDate = const Value.absent(),
                Value<String?> goalId = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<DateTime?> archivedAt = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> completedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TasksCompanion.insert(
                id: id,
                title: title,
                description: description,
                status: status,
                priority: priority,
                dueDate: dueDate,
                plannedDate: plannedDate,
                goalId: goalId,
                deletedAt: deletedAt,
                archivedAt: archivedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                completedAt: completedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$TasksTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({goalId = false}) {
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
                    if (goalId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.goalId,
                                referencedTable: $$TasksTableReferences
                                    ._goalIdTable(db),
                                referencedColumn: $$TasksTableReferences
                                    ._goalIdTable(db)
                                    .id,
                              )
                              as T;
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

typedef $$TasksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TasksTable,
      Task,
      $$TasksTableFilterComposer,
      $$TasksTableOrderingComposer,
      $$TasksTableAnnotationComposer,
      $$TasksTableCreateCompanionBuilder,
      $$TasksTableUpdateCompanionBuilder,
      (Task, $$TasksTableReferences),
      Task,
      PrefetchHooks Function({bool goalId})
    >;
typedef $$GoalHistoryEventsTableCreateCompanionBuilder =
    GoalHistoryEventsCompanion Function({
      required String id,
      required String goalId,
      required GoalHistoryEventType eventType,
      required DateTime occurredAt,
      Value<String?> previousStatus,
      Value<String?> newStatus,
      Value<int> rowid,
    });
typedef $$GoalHistoryEventsTableUpdateCompanionBuilder =
    GoalHistoryEventsCompanion Function({
      Value<String> id,
      Value<String> goalId,
      Value<GoalHistoryEventType> eventType,
      Value<DateTime> occurredAt,
      Value<String?> previousStatus,
      Value<String?> newStatus,
      Value<int> rowid,
    });

final class $$GoalHistoryEventsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $GoalHistoryEventsTable,
          GoalHistoryEvent
        > {
  $$GoalHistoryEventsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $GoalsTable _goalIdTable(_$AppDatabase db) => db.goals.createAlias(
    $_aliasNameGenerator(db.goalHistoryEvents.goalId, db.goals.id),
  );

  $$GoalsTableProcessedTableManager get goalId {
    final $_column = $_itemColumn<String>('goal_id')!;

    final manager = $$GoalsTableTableManager(
      $_db,
      $_db.goals,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_goalIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$GoalHistoryEventsTableFilterComposer
    extends Composer<_$AppDatabase, $GoalHistoryEventsTable> {
  $$GoalHistoryEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<
    GoalHistoryEventType,
    GoalHistoryEventType,
    String
  >
  get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get previousStatus => $composableBuilder(
    column: $table.previousStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get newStatus => $composableBuilder(
    column: $table.newStatus,
    builder: (column) => ColumnFilters(column),
  );

  $$GoalsTableFilterComposer get goalId {
    final $$GoalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.goalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableFilterComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GoalHistoryEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $GoalHistoryEventsTable> {
  $$GoalHistoryEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get previousStatus => $composableBuilder(
    column: $table.previousStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get newStatus => $composableBuilder(
    column: $table.newStatus,
    builder: (column) => ColumnOrderings(column),
  );

  $$GoalsTableOrderingComposer get goalId {
    final $$GoalsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.goalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableOrderingComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GoalHistoryEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GoalHistoryEventsTable> {
  $$GoalHistoryEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<GoalHistoryEventType, String>
  get eventType =>
      $composableBuilder(column: $table.eventType, builder: (column) => column);

  GeneratedColumn<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get previousStatus => $composableBuilder(
    column: $table.previousStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get newStatus =>
      $composableBuilder(column: $table.newStatus, builder: (column) => column);

  $$GoalsTableAnnotationComposer get goalId {
    final $$GoalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.goalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableAnnotationComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GoalHistoryEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GoalHistoryEventsTable,
          GoalHistoryEvent,
          $$GoalHistoryEventsTableFilterComposer,
          $$GoalHistoryEventsTableOrderingComposer,
          $$GoalHistoryEventsTableAnnotationComposer,
          $$GoalHistoryEventsTableCreateCompanionBuilder,
          $$GoalHistoryEventsTableUpdateCompanionBuilder,
          (GoalHistoryEvent, $$GoalHistoryEventsTableReferences),
          GoalHistoryEvent,
          PrefetchHooks Function({bool goalId})
        > {
  $$GoalHistoryEventsTableTableManager(
    _$AppDatabase db,
    $GoalHistoryEventsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GoalHistoryEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GoalHistoryEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GoalHistoryEventsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> goalId = const Value.absent(),
                Value<GoalHistoryEventType> eventType = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<String?> previousStatus = const Value.absent(),
                Value<String?> newStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GoalHistoryEventsCompanion(
                id: id,
                goalId: goalId,
                eventType: eventType,
                occurredAt: occurredAt,
                previousStatus: previousStatus,
                newStatus: newStatus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String goalId,
                required GoalHistoryEventType eventType,
                required DateTime occurredAt,
                Value<String?> previousStatus = const Value.absent(),
                Value<String?> newStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GoalHistoryEventsCompanion.insert(
                id: id,
                goalId: goalId,
                eventType: eventType,
                occurredAt: occurredAt,
                previousStatus: previousStatus,
                newStatus: newStatus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$GoalHistoryEventsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({goalId = false}) {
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
                    if (goalId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.goalId,
                                referencedTable:
                                    $$GoalHistoryEventsTableReferences
                                        ._goalIdTable(db),
                                referencedColumn:
                                    $$GoalHistoryEventsTableReferences
                                        ._goalIdTable(db)
                                        .id,
                              )
                              as T;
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

typedef $$GoalHistoryEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GoalHistoryEventsTable,
      GoalHistoryEvent,
      $$GoalHistoryEventsTableFilterComposer,
      $$GoalHistoryEventsTableOrderingComposer,
      $$GoalHistoryEventsTableAnnotationComposer,
      $$GoalHistoryEventsTableCreateCompanionBuilder,
      $$GoalHistoryEventsTableUpdateCompanionBuilder,
      (GoalHistoryEvent, $$GoalHistoryEventsTableReferences),
      GoalHistoryEvent,
      PrefetchHooks Function({bool goalId})
    >;
typedef $$TaskHistoryEventsTableCreateCompanionBuilder =
    TaskHistoryEventsCompanion Function({
      required String id,
      required String taskId,
      required TaskHistoryEventType eventType,
      required DateTime occurredAt,
      Value<DateTime?> previousPlannedDate,
      Value<DateTime?> newPlannedDate,
      Value<DateTime?> previousDueDate,
      Value<DateTime?> newDueDate,
      Value<String?> previousStatus,
      Value<String?> newStatus,
      Value<String?> previousGoalId,
      Value<String?> newGoalId,
      Value<int> rowid,
    });
typedef $$TaskHistoryEventsTableUpdateCompanionBuilder =
    TaskHistoryEventsCompanion Function({
      Value<String> id,
      Value<String> taskId,
      Value<TaskHistoryEventType> eventType,
      Value<DateTime> occurredAt,
      Value<DateTime?> previousPlannedDate,
      Value<DateTime?> newPlannedDate,
      Value<DateTime?> previousDueDate,
      Value<DateTime?> newDueDate,
      Value<String?> previousStatus,
      Value<String?> newStatus,
      Value<String?> previousGoalId,
      Value<String?> newGoalId,
      Value<int> rowid,
    });

class $$TaskHistoryEventsTableFilterComposer
    extends Composer<_$AppDatabase, $TaskHistoryEventsTable> {
  $$TaskHistoryEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<
    TaskHistoryEventType,
    TaskHistoryEventType,
    String
  >
  get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get previousPlannedDate => $composableBuilder(
    column: $table.previousPlannedDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get newPlannedDate => $composableBuilder(
    column: $table.newPlannedDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get previousDueDate => $composableBuilder(
    column: $table.previousDueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get newDueDate => $composableBuilder(
    column: $table.newDueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get previousStatus => $composableBuilder(
    column: $table.previousStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get newStatus => $composableBuilder(
    column: $table.newStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get previousGoalId => $composableBuilder(
    column: $table.previousGoalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get newGoalId => $composableBuilder(
    column: $table.newGoalId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TaskHistoryEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $TaskHistoryEventsTable> {
  $$TaskHistoryEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get previousPlannedDate => $composableBuilder(
    column: $table.previousPlannedDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get newPlannedDate => $composableBuilder(
    column: $table.newPlannedDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get previousDueDate => $composableBuilder(
    column: $table.previousDueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get newDueDate => $composableBuilder(
    column: $table.newDueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get previousStatus => $composableBuilder(
    column: $table.previousStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get newStatus => $composableBuilder(
    column: $table.newStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get previousGoalId => $composableBuilder(
    column: $table.previousGoalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get newGoalId => $composableBuilder(
    column: $table.newGoalId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TaskHistoryEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TaskHistoryEventsTable> {
  $$TaskHistoryEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TaskHistoryEventType, String>
  get eventType =>
      $composableBuilder(column: $table.eventType, builder: (column) => column);

  GeneratedColumn<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get previousPlannedDate => $composableBuilder(
    column: $table.previousPlannedDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get newPlannedDate => $composableBuilder(
    column: $table.newPlannedDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get previousDueDate => $composableBuilder(
    column: $table.previousDueDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get newDueDate => $composableBuilder(
    column: $table.newDueDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get previousStatus => $composableBuilder(
    column: $table.previousStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get newStatus =>
      $composableBuilder(column: $table.newStatus, builder: (column) => column);

  GeneratedColumn<String> get previousGoalId => $composableBuilder(
    column: $table.previousGoalId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get newGoalId =>
      $composableBuilder(column: $table.newGoalId, builder: (column) => column);
}

class $$TaskHistoryEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TaskHistoryEventsTable,
          TaskHistoryEvent,
          $$TaskHistoryEventsTableFilterComposer,
          $$TaskHistoryEventsTableOrderingComposer,
          $$TaskHistoryEventsTableAnnotationComposer,
          $$TaskHistoryEventsTableCreateCompanionBuilder,
          $$TaskHistoryEventsTableUpdateCompanionBuilder,
          (
            TaskHistoryEvent,
            BaseReferences<
              _$AppDatabase,
              $TaskHistoryEventsTable,
              TaskHistoryEvent
            >,
          ),
          TaskHistoryEvent,
          PrefetchHooks Function()
        > {
  $$TaskHistoryEventsTableTableManager(
    _$AppDatabase db,
    $TaskHistoryEventsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TaskHistoryEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TaskHistoryEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TaskHistoryEventsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> taskId = const Value.absent(),
                Value<TaskHistoryEventType> eventType = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<DateTime?> previousPlannedDate = const Value.absent(),
                Value<DateTime?> newPlannedDate = const Value.absent(),
                Value<DateTime?> previousDueDate = const Value.absent(),
                Value<DateTime?> newDueDate = const Value.absent(),
                Value<String?> previousStatus = const Value.absent(),
                Value<String?> newStatus = const Value.absent(),
                Value<String?> previousGoalId = const Value.absent(),
                Value<String?> newGoalId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TaskHistoryEventsCompanion(
                id: id,
                taskId: taskId,
                eventType: eventType,
                occurredAt: occurredAt,
                previousPlannedDate: previousPlannedDate,
                newPlannedDate: newPlannedDate,
                previousDueDate: previousDueDate,
                newDueDate: newDueDate,
                previousStatus: previousStatus,
                newStatus: newStatus,
                previousGoalId: previousGoalId,
                newGoalId: newGoalId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String taskId,
                required TaskHistoryEventType eventType,
                required DateTime occurredAt,
                Value<DateTime?> previousPlannedDate = const Value.absent(),
                Value<DateTime?> newPlannedDate = const Value.absent(),
                Value<DateTime?> previousDueDate = const Value.absent(),
                Value<DateTime?> newDueDate = const Value.absent(),
                Value<String?> previousStatus = const Value.absent(),
                Value<String?> newStatus = const Value.absent(),
                Value<String?> previousGoalId = const Value.absent(),
                Value<String?> newGoalId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TaskHistoryEventsCompanion.insert(
                id: id,
                taskId: taskId,
                eventType: eventType,
                occurredAt: occurredAt,
                previousPlannedDate: previousPlannedDate,
                newPlannedDate: newPlannedDate,
                previousDueDate: previousDueDate,
                newDueDate: newDueDate,
                previousStatus: previousStatus,
                newStatus: newStatus,
                previousGoalId: previousGoalId,
                newGoalId: newGoalId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TaskHistoryEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TaskHistoryEventsTable,
      TaskHistoryEvent,
      $$TaskHistoryEventsTableFilterComposer,
      $$TaskHistoryEventsTableOrderingComposer,
      $$TaskHistoryEventsTableAnnotationComposer,
      $$TaskHistoryEventsTableCreateCompanionBuilder,
      $$TaskHistoryEventsTableUpdateCompanionBuilder,
      (
        TaskHistoryEvent,
        BaseReferences<
          _$AppDatabase,
          $TaskHistoryEventsTable,
          TaskHistoryEvent
        >,
      ),
      TaskHistoryEvent,
      PrefetchHooks Function()
    >;
typedef $$ReminderPreferencesTableCreateCompanionBuilder =
    ReminderPreferencesCompanion Function({
      required String id,
      Value<bool> remindersEnabled,
      Value<bool> quietHoursEnabled,
      Value<int> quietHoursStartMinute,
      Value<int> quietHoursEndMinute,
      required int updatedAtUtcMs,
      Value<int> rowid,
    });
typedef $$ReminderPreferencesTableUpdateCompanionBuilder =
    ReminderPreferencesCompanion Function({
      Value<String> id,
      Value<bool> remindersEnabled,
      Value<bool> quietHoursEnabled,
      Value<int> quietHoursStartMinute,
      Value<int> quietHoursEndMinute,
      Value<int> updatedAtUtcMs,
      Value<int> rowid,
    });

class $$ReminderPreferencesTableFilterComposer
    extends Composer<_$AppDatabase, $ReminderPreferencesTable> {
  $$ReminderPreferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get remindersEnabled => $composableBuilder(
    column: $table.remindersEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get quietHoursEnabled => $composableBuilder(
    column: $table.quietHoursEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quietHoursStartMinute => $composableBuilder(
    column: $table.quietHoursStartMinute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quietHoursEndMinute => $composableBuilder(
    column: $table.quietHoursEndMinute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtUtcMs => $composableBuilder(
    column: $table.updatedAtUtcMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReminderPreferencesTableOrderingComposer
    extends Composer<_$AppDatabase, $ReminderPreferencesTable> {
  $$ReminderPreferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get remindersEnabled => $composableBuilder(
    column: $table.remindersEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get quietHoursEnabled => $composableBuilder(
    column: $table.quietHoursEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quietHoursStartMinute => $composableBuilder(
    column: $table.quietHoursStartMinute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quietHoursEndMinute => $composableBuilder(
    column: $table.quietHoursEndMinute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtUtcMs => $composableBuilder(
    column: $table.updatedAtUtcMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReminderPreferencesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReminderPreferencesTable> {
  $$ReminderPreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get remindersEnabled => $composableBuilder(
    column: $table.remindersEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get quietHoursEnabled => $composableBuilder(
    column: $table.quietHoursEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get quietHoursStartMinute => $composableBuilder(
    column: $table.quietHoursStartMinute,
    builder: (column) => column,
  );

  GeneratedColumn<int> get quietHoursEndMinute => $composableBuilder(
    column: $table.quietHoursEndMinute,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtUtcMs => $composableBuilder(
    column: $table.updatedAtUtcMs,
    builder: (column) => column,
  );
}

class $$ReminderPreferencesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReminderPreferencesTable,
          ReminderPreference,
          $$ReminderPreferencesTableFilterComposer,
          $$ReminderPreferencesTableOrderingComposer,
          $$ReminderPreferencesTableAnnotationComposer,
          $$ReminderPreferencesTableCreateCompanionBuilder,
          $$ReminderPreferencesTableUpdateCompanionBuilder,
          (
            ReminderPreference,
            BaseReferences<
              _$AppDatabase,
              $ReminderPreferencesTable,
              ReminderPreference
            >,
          ),
          ReminderPreference,
          PrefetchHooks Function()
        > {
  $$ReminderPreferencesTableTableManager(
    _$AppDatabase db,
    $ReminderPreferencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReminderPreferencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReminderPreferencesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ReminderPreferencesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<bool> remindersEnabled = const Value.absent(),
                Value<bool> quietHoursEnabled = const Value.absent(),
                Value<int> quietHoursStartMinute = const Value.absent(),
                Value<int> quietHoursEndMinute = const Value.absent(),
                Value<int> updatedAtUtcMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReminderPreferencesCompanion(
                id: id,
                remindersEnabled: remindersEnabled,
                quietHoursEnabled: quietHoursEnabled,
                quietHoursStartMinute: quietHoursStartMinute,
                quietHoursEndMinute: quietHoursEndMinute,
                updatedAtUtcMs: updatedAtUtcMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<bool> remindersEnabled = const Value.absent(),
                Value<bool> quietHoursEnabled = const Value.absent(),
                Value<int> quietHoursStartMinute = const Value.absent(),
                Value<int> quietHoursEndMinute = const Value.absent(),
                required int updatedAtUtcMs,
                Value<int> rowid = const Value.absent(),
              }) => ReminderPreferencesCompanion.insert(
                id: id,
                remindersEnabled: remindersEnabled,
                quietHoursEnabled: quietHoursEnabled,
                quietHoursStartMinute: quietHoursStartMinute,
                quietHoursEndMinute: quietHoursEndMinute,
                updatedAtUtcMs: updatedAtUtcMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReminderPreferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReminderPreferencesTable,
      ReminderPreference,
      $$ReminderPreferencesTableFilterComposer,
      $$ReminderPreferencesTableOrderingComposer,
      $$ReminderPreferencesTableAnnotationComposer,
      $$ReminderPreferencesTableCreateCompanionBuilder,
      $$ReminderPreferencesTableUpdateCompanionBuilder,
      (
        ReminderPreference,
        BaseReferences<
          _$AppDatabase,
          $ReminderPreferencesTable,
          ReminderPreference
        >,
      ),
      ReminderPreference,
      PrefetchHooks Function()
    >;
typedef $$ReminderWindowPreferencesTableCreateCompanionBuilder =
    ReminderWindowPreferencesCompanion Function({
      required String windowId,
      required bool enabled,
      required int localMinuteOfDay,
      required int updatedAtUtcMs,
      Value<int> rowid,
    });
typedef $$ReminderWindowPreferencesTableUpdateCompanionBuilder =
    ReminderWindowPreferencesCompanion Function({
      Value<String> windowId,
      Value<bool> enabled,
      Value<int> localMinuteOfDay,
      Value<int> updatedAtUtcMs,
      Value<int> rowid,
    });

class $$ReminderWindowPreferencesTableFilterComposer
    extends Composer<_$AppDatabase, $ReminderWindowPreferencesTable> {
  $$ReminderWindowPreferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get windowId => $composableBuilder(
    column: $table.windowId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localMinuteOfDay => $composableBuilder(
    column: $table.localMinuteOfDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtUtcMs => $composableBuilder(
    column: $table.updatedAtUtcMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReminderWindowPreferencesTableOrderingComposer
    extends Composer<_$AppDatabase, $ReminderWindowPreferencesTable> {
  $$ReminderWindowPreferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get windowId => $composableBuilder(
    column: $table.windowId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localMinuteOfDay => $composableBuilder(
    column: $table.localMinuteOfDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtUtcMs => $composableBuilder(
    column: $table.updatedAtUtcMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReminderWindowPreferencesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReminderWindowPreferencesTable> {
  $$ReminderWindowPreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get windowId =>
      $composableBuilder(column: $table.windowId, builder: (column) => column);

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<int> get localMinuteOfDay => $composableBuilder(
    column: $table.localMinuteOfDay,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtUtcMs => $composableBuilder(
    column: $table.updatedAtUtcMs,
    builder: (column) => column,
  );
}

class $$ReminderWindowPreferencesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReminderWindowPreferencesTable,
          ReminderWindowPreference,
          $$ReminderWindowPreferencesTableFilterComposer,
          $$ReminderWindowPreferencesTableOrderingComposer,
          $$ReminderWindowPreferencesTableAnnotationComposer,
          $$ReminderWindowPreferencesTableCreateCompanionBuilder,
          $$ReminderWindowPreferencesTableUpdateCompanionBuilder,
          (
            ReminderWindowPreference,
            BaseReferences<
              _$AppDatabase,
              $ReminderWindowPreferencesTable,
              ReminderWindowPreference
            >,
          ),
          ReminderWindowPreference,
          PrefetchHooks Function()
        > {
  $$ReminderWindowPreferencesTableTableManager(
    _$AppDatabase db,
    $ReminderWindowPreferencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReminderWindowPreferencesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ReminderWindowPreferencesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ReminderWindowPreferencesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> windowId = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<int> localMinuteOfDay = const Value.absent(),
                Value<int> updatedAtUtcMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReminderWindowPreferencesCompanion(
                windowId: windowId,
                enabled: enabled,
                localMinuteOfDay: localMinuteOfDay,
                updatedAtUtcMs: updatedAtUtcMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String windowId,
                required bool enabled,
                required int localMinuteOfDay,
                required int updatedAtUtcMs,
                Value<int> rowid = const Value.absent(),
              }) => ReminderWindowPreferencesCompanion.insert(
                windowId: windowId,
                enabled: enabled,
                localMinuteOfDay: localMinuteOfDay,
                updatedAtUtcMs: updatedAtUtcMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReminderWindowPreferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReminderWindowPreferencesTable,
      ReminderWindowPreference,
      $$ReminderWindowPreferencesTableFilterComposer,
      $$ReminderWindowPreferencesTableOrderingComposer,
      $$ReminderWindowPreferencesTableAnnotationComposer,
      $$ReminderWindowPreferencesTableCreateCompanionBuilder,
      $$ReminderWindowPreferencesTableUpdateCompanionBuilder,
      (
        ReminderWindowPreference,
        BaseReferences<
          _$AppDatabase,
          $ReminderWindowPreferencesTable,
          ReminderWindowPreference
        >,
      ),
      ReminderWindowPreference,
      PrefetchHooks Function()
    >;
typedef $$ReminderCheckInRecordsTableCreateCompanionBuilder =
    ReminderCheckInRecordsCompanion Function({
      required String localDateKey,
      required String windowId,
      required int windowMinuteOfDay,
      required int evaluatedAtUtcMs,
      Value<int?> opportunityExpiryUtcMs,
      Value<int?> catchUpUntilUtcMs,
      Value<String?> decisionCode,
      required String state,
      required int attemptCount,
      Value<int?> lastAttemptAtUtcMs,
      Value<int?> platformAcceptedAtUtcMs,
      Value<String?> lastErrorCode,
      Value<int> rowid,
    });
typedef $$ReminderCheckInRecordsTableUpdateCompanionBuilder =
    ReminderCheckInRecordsCompanion Function({
      Value<String> localDateKey,
      Value<String> windowId,
      Value<int> windowMinuteOfDay,
      Value<int> evaluatedAtUtcMs,
      Value<int?> opportunityExpiryUtcMs,
      Value<int?> catchUpUntilUtcMs,
      Value<String?> decisionCode,
      Value<String> state,
      Value<int> attemptCount,
      Value<int?> lastAttemptAtUtcMs,
      Value<int?> platformAcceptedAtUtcMs,
      Value<String?> lastErrorCode,
      Value<int> rowid,
    });

class $$ReminderCheckInRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $ReminderCheckInRecordsTable> {
  $$ReminderCheckInRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get localDateKey => $composableBuilder(
    column: $table.localDateKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get windowId => $composableBuilder(
    column: $table.windowId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get windowMinuteOfDay => $composableBuilder(
    column: $table.windowMinuteOfDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get evaluatedAtUtcMs => $composableBuilder(
    column: $table.evaluatedAtUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get opportunityExpiryUtcMs => $composableBuilder(
    column: $table.opportunityExpiryUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get catchUpUntilUtcMs => $composableBuilder(
    column: $table.catchUpUntilUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get decisionCode => $composableBuilder(
    column: $table.decisionCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastAttemptAtUtcMs => $composableBuilder(
    column: $table.lastAttemptAtUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get platformAcceptedAtUtcMs => $composableBuilder(
    column: $table.platformAcceptedAtUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReminderCheckInRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReminderCheckInRecordsTable> {
  $$ReminderCheckInRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get localDateKey => $composableBuilder(
    column: $table.localDateKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get windowId => $composableBuilder(
    column: $table.windowId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get windowMinuteOfDay => $composableBuilder(
    column: $table.windowMinuteOfDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get evaluatedAtUtcMs => $composableBuilder(
    column: $table.evaluatedAtUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get opportunityExpiryUtcMs => $composableBuilder(
    column: $table.opportunityExpiryUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get catchUpUntilUtcMs => $composableBuilder(
    column: $table.catchUpUntilUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get decisionCode => $composableBuilder(
    column: $table.decisionCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastAttemptAtUtcMs => $composableBuilder(
    column: $table.lastAttemptAtUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get platformAcceptedAtUtcMs => $composableBuilder(
    column: $table.platformAcceptedAtUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReminderCheckInRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReminderCheckInRecordsTable> {
  $$ReminderCheckInRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get localDateKey => $composableBuilder(
    column: $table.localDateKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get windowId =>
      $composableBuilder(column: $table.windowId, builder: (column) => column);

  GeneratedColumn<int> get windowMinuteOfDay => $composableBuilder(
    column: $table.windowMinuteOfDay,
    builder: (column) => column,
  );

  GeneratedColumn<int> get evaluatedAtUtcMs => $composableBuilder(
    column: $table.evaluatedAtUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get opportunityExpiryUtcMs => $composableBuilder(
    column: $table.opportunityExpiryUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get catchUpUntilUtcMs => $composableBuilder(
    column: $table.catchUpUntilUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get decisionCode => $composableBuilder(
    column: $table.decisionCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastAttemptAtUtcMs => $composableBuilder(
    column: $table.lastAttemptAtUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get platformAcceptedAtUtcMs => $composableBuilder(
    column: $table.platformAcceptedAtUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => column,
  );
}

class $$ReminderCheckInRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReminderCheckInRecordsTable,
          ReminderCheckInRecord,
          $$ReminderCheckInRecordsTableFilterComposer,
          $$ReminderCheckInRecordsTableOrderingComposer,
          $$ReminderCheckInRecordsTableAnnotationComposer,
          $$ReminderCheckInRecordsTableCreateCompanionBuilder,
          $$ReminderCheckInRecordsTableUpdateCompanionBuilder,
          (
            ReminderCheckInRecord,
            BaseReferences<
              _$AppDatabase,
              $ReminderCheckInRecordsTable,
              ReminderCheckInRecord
            >,
          ),
          ReminderCheckInRecord,
          PrefetchHooks Function()
        > {
  $$ReminderCheckInRecordsTableTableManager(
    _$AppDatabase db,
    $ReminderCheckInRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReminderCheckInRecordsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ReminderCheckInRecordsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ReminderCheckInRecordsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> localDateKey = const Value.absent(),
                Value<String> windowId = const Value.absent(),
                Value<int> windowMinuteOfDay = const Value.absent(),
                Value<int> evaluatedAtUtcMs = const Value.absent(),
                Value<int?> opportunityExpiryUtcMs = const Value.absent(),
                Value<int?> catchUpUntilUtcMs = const Value.absent(),
                Value<String?> decisionCode = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> attemptCount = const Value.absent(),
                Value<int?> lastAttemptAtUtcMs = const Value.absent(),
                Value<int?> platformAcceptedAtUtcMs = const Value.absent(),
                Value<String?> lastErrorCode = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReminderCheckInRecordsCompanion(
                localDateKey: localDateKey,
                windowId: windowId,
                windowMinuteOfDay: windowMinuteOfDay,
                evaluatedAtUtcMs: evaluatedAtUtcMs,
                opportunityExpiryUtcMs: opportunityExpiryUtcMs,
                catchUpUntilUtcMs: catchUpUntilUtcMs,
                decisionCode: decisionCode,
                state: state,
                attemptCount: attemptCount,
                lastAttemptAtUtcMs: lastAttemptAtUtcMs,
                platformAcceptedAtUtcMs: platformAcceptedAtUtcMs,
                lastErrorCode: lastErrorCode,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String localDateKey,
                required String windowId,
                required int windowMinuteOfDay,
                required int evaluatedAtUtcMs,
                Value<int?> opportunityExpiryUtcMs = const Value.absent(),
                Value<int?> catchUpUntilUtcMs = const Value.absent(),
                Value<String?> decisionCode = const Value.absent(),
                required String state,
                required int attemptCount,
                Value<int?> lastAttemptAtUtcMs = const Value.absent(),
                Value<int?> platformAcceptedAtUtcMs = const Value.absent(),
                Value<String?> lastErrorCode = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReminderCheckInRecordsCompanion.insert(
                localDateKey: localDateKey,
                windowId: windowId,
                windowMinuteOfDay: windowMinuteOfDay,
                evaluatedAtUtcMs: evaluatedAtUtcMs,
                opportunityExpiryUtcMs: opportunityExpiryUtcMs,
                catchUpUntilUtcMs: catchUpUntilUtcMs,
                decisionCode: decisionCode,
                state: state,
                attemptCount: attemptCount,
                lastAttemptAtUtcMs: lastAttemptAtUtcMs,
                platformAcceptedAtUtcMs: platformAcceptedAtUtcMs,
                lastErrorCode: lastErrorCode,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReminderCheckInRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReminderCheckInRecordsTable,
      ReminderCheckInRecord,
      $$ReminderCheckInRecordsTableFilterComposer,
      $$ReminderCheckInRecordsTableOrderingComposer,
      $$ReminderCheckInRecordsTableAnnotationComposer,
      $$ReminderCheckInRecordsTableCreateCompanionBuilder,
      $$ReminderCheckInRecordsTableUpdateCompanionBuilder,
      (
        ReminderCheckInRecord,
        BaseReferences<
          _$AppDatabase,
          $ReminderCheckInRecordsTable,
          ReminderCheckInRecord
        >,
      ),
      ReminderCheckInRecord,
      PrefetchHooks Function()
    >;
typedef $$ReminderWorkAttemptsTableCreateCompanionBuilder =
    ReminderWorkAttemptsCompanion Function({
      required String localDateKey,
      required String windowId,
      required int scheduledStartUtcMs,
      required int originalExpiryUtcMs,
      Value<int?> catchUpUntilUtcMs,
      required int attemptCount,
      Value<String> opportunityState,
      Value<String?> coalescedIntoWindowId,
      required bool inProgress,
      Value<int?> ownerProcessId,
      Value<int?> leaseUntilUtcMs,
      required int updatedAtUtcMs,
      Value<int> rowid,
    });
typedef $$ReminderWorkAttemptsTableUpdateCompanionBuilder =
    ReminderWorkAttemptsCompanion Function({
      Value<String> localDateKey,
      Value<String> windowId,
      Value<int> scheduledStartUtcMs,
      Value<int> originalExpiryUtcMs,
      Value<int?> catchUpUntilUtcMs,
      Value<int> attemptCount,
      Value<String> opportunityState,
      Value<String?> coalescedIntoWindowId,
      Value<bool> inProgress,
      Value<int?> ownerProcessId,
      Value<int?> leaseUntilUtcMs,
      Value<int> updatedAtUtcMs,
      Value<int> rowid,
    });

class $$ReminderWorkAttemptsTableFilterComposer
    extends Composer<_$AppDatabase, $ReminderWorkAttemptsTable> {
  $$ReminderWorkAttemptsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get localDateKey => $composableBuilder(
    column: $table.localDateKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get windowId => $composableBuilder(
    column: $table.windowId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scheduledStartUtcMs => $composableBuilder(
    column: $table.scheduledStartUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get originalExpiryUtcMs => $composableBuilder(
    column: $table.originalExpiryUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get catchUpUntilUtcMs => $composableBuilder(
    column: $table.catchUpUntilUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opportunityState => $composableBuilder(
    column: $table.opportunityState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coalescedIntoWindowId => $composableBuilder(
    column: $table.coalescedIntoWindowId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get inProgress => $composableBuilder(
    column: $table.inProgress,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ownerProcessId => $composableBuilder(
    column: $table.ownerProcessId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get leaseUntilUtcMs => $composableBuilder(
    column: $table.leaseUntilUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtUtcMs => $composableBuilder(
    column: $table.updatedAtUtcMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReminderWorkAttemptsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReminderWorkAttemptsTable> {
  $$ReminderWorkAttemptsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get localDateKey => $composableBuilder(
    column: $table.localDateKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get windowId => $composableBuilder(
    column: $table.windowId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scheduledStartUtcMs => $composableBuilder(
    column: $table.scheduledStartUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get originalExpiryUtcMs => $composableBuilder(
    column: $table.originalExpiryUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get catchUpUntilUtcMs => $composableBuilder(
    column: $table.catchUpUntilUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opportunityState => $composableBuilder(
    column: $table.opportunityState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coalescedIntoWindowId => $composableBuilder(
    column: $table.coalescedIntoWindowId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get inProgress => $composableBuilder(
    column: $table.inProgress,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ownerProcessId => $composableBuilder(
    column: $table.ownerProcessId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get leaseUntilUtcMs => $composableBuilder(
    column: $table.leaseUntilUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtUtcMs => $composableBuilder(
    column: $table.updatedAtUtcMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReminderWorkAttemptsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReminderWorkAttemptsTable> {
  $$ReminderWorkAttemptsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get localDateKey => $composableBuilder(
    column: $table.localDateKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get windowId =>
      $composableBuilder(column: $table.windowId, builder: (column) => column);

  GeneratedColumn<int> get scheduledStartUtcMs => $composableBuilder(
    column: $table.scheduledStartUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get originalExpiryUtcMs => $composableBuilder(
    column: $table.originalExpiryUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get catchUpUntilUtcMs => $composableBuilder(
    column: $table.catchUpUntilUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get opportunityState => $composableBuilder(
    column: $table.opportunityState,
    builder: (column) => column,
  );

  GeneratedColumn<String> get coalescedIntoWindowId => $composableBuilder(
    column: $table.coalescedIntoWindowId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get inProgress => $composableBuilder(
    column: $table.inProgress,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ownerProcessId => $composableBuilder(
    column: $table.ownerProcessId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get leaseUntilUtcMs => $composableBuilder(
    column: $table.leaseUntilUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtUtcMs => $composableBuilder(
    column: $table.updatedAtUtcMs,
    builder: (column) => column,
  );
}

class $$ReminderWorkAttemptsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReminderWorkAttemptsTable,
          ReminderWorkAttempt,
          $$ReminderWorkAttemptsTableFilterComposer,
          $$ReminderWorkAttemptsTableOrderingComposer,
          $$ReminderWorkAttemptsTableAnnotationComposer,
          $$ReminderWorkAttemptsTableCreateCompanionBuilder,
          $$ReminderWorkAttemptsTableUpdateCompanionBuilder,
          (
            ReminderWorkAttempt,
            BaseReferences<
              _$AppDatabase,
              $ReminderWorkAttemptsTable,
              ReminderWorkAttempt
            >,
          ),
          ReminderWorkAttempt,
          PrefetchHooks Function()
        > {
  $$ReminderWorkAttemptsTableTableManager(
    _$AppDatabase db,
    $ReminderWorkAttemptsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReminderWorkAttemptsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReminderWorkAttemptsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ReminderWorkAttemptsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> localDateKey = const Value.absent(),
                Value<String> windowId = const Value.absent(),
                Value<int> scheduledStartUtcMs = const Value.absent(),
                Value<int> originalExpiryUtcMs = const Value.absent(),
                Value<int?> catchUpUntilUtcMs = const Value.absent(),
                Value<int> attemptCount = const Value.absent(),
                Value<String> opportunityState = const Value.absent(),
                Value<String?> coalescedIntoWindowId = const Value.absent(),
                Value<bool> inProgress = const Value.absent(),
                Value<int?> ownerProcessId = const Value.absent(),
                Value<int?> leaseUntilUtcMs = const Value.absent(),
                Value<int> updatedAtUtcMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReminderWorkAttemptsCompanion(
                localDateKey: localDateKey,
                windowId: windowId,
                scheduledStartUtcMs: scheduledStartUtcMs,
                originalExpiryUtcMs: originalExpiryUtcMs,
                catchUpUntilUtcMs: catchUpUntilUtcMs,
                attemptCount: attemptCount,
                opportunityState: opportunityState,
                coalescedIntoWindowId: coalescedIntoWindowId,
                inProgress: inProgress,
                ownerProcessId: ownerProcessId,
                leaseUntilUtcMs: leaseUntilUtcMs,
                updatedAtUtcMs: updatedAtUtcMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String localDateKey,
                required String windowId,
                required int scheduledStartUtcMs,
                required int originalExpiryUtcMs,
                Value<int?> catchUpUntilUtcMs = const Value.absent(),
                required int attemptCount,
                Value<String> opportunityState = const Value.absent(),
                Value<String?> coalescedIntoWindowId = const Value.absent(),
                required bool inProgress,
                Value<int?> ownerProcessId = const Value.absent(),
                Value<int?> leaseUntilUtcMs = const Value.absent(),
                required int updatedAtUtcMs,
                Value<int> rowid = const Value.absent(),
              }) => ReminderWorkAttemptsCompanion.insert(
                localDateKey: localDateKey,
                windowId: windowId,
                scheduledStartUtcMs: scheduledStartUtcMs,
                originalExpiryUtcMs: originalExpiryUtcMs,
                catchUpUntilUtcMs: catchUpUntilUtcMs,
                attemptCount: attemptCount,
                opportunityState: opportunityState,
                coalescedIntoWindowId: coalescedIntoWindowId,
                inProgress: inProgress,
                ownerProcessId: ownerProcessId,
                leaseUntilUtcMs: leaseUntilUtcMs,
                updatedAtUtcMs: updatedAtUtcMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReminderWorkAttemptsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReminderWorkAttemptsTable,
      ReminderWorkAttempt,
      $$ReminderWorkAttemptsTableFilterComposer,
      $$ReminderWorkAttemptsTableOrderingComposer,
      $$ReminderWorkAttemptsTableAnnotationComposer,
      $$ReminderWorkAttemptsTableCreateCompanionBuilder,
      $$ReminderWorkAttemptsTableUpdateCompanionBuilder,
      (
        ReminderWorkAttempt,
        BaseReferences<
          _$AppDatabase,
          $ReminderWorkAttemptsTable,
          ReminderWorkAttempt
        >,
      ),
      ReminderWorkAttempt,
      PrefetchHooks Function()
    >;
typedef $$ReminderExecutionEventsTableCreateCompanionBuilder =
    ReminderExecutionEventsCompanion Function({
      required String eventId,
      Value<String?> executionId,
      required String opportunityKey,
      required String eventType,
      required int occurredAtUtcMs,
      Value<String?> localDateKey,
      Value<String?> windowId,
      Value<int?> scheduledStartUtcMs,
      Value<int?> originalExpiryUtcMs,
      Value<int?> catchUpUntilUtcMs,
      Value<int?> evaluationAtUtcMs,
      Value<String?> outcomeCode,
      Value<String?> reasonCode,
      Value<bool?> opportunityExpired,
      Value<String?> attemptReservationStatus,
      Value<int?> attemptCount,
      Value<int?> eligiblePendingTaskCount,
      Value<String?> contentProviderId,
      Value<String?> contentCategory,
      Value<int?> durationMs,
      Value<String?> errorType,
      Value<int> rowid,
    });
typedef $$ReminderExecutionEventsTableUpdateCompanionBuilder =
    ReminderExecutionEventsCompanion Function({
      Value<String> eventId,
      Value<String?> executionId,
      Value<String> opportunityKey,
      Value<String> eventType,
      Value<int> occurredAtUtcMs,
      Value<String?> localDateKey,
      Value<String?> windowId,
      Value<int?> scheduledStartUtcMs,
      Value<int?> originalExpiryUtcMs,
      Value<int?> catchUpUntilUtcMs,
      Value<int?> evaluationAtUtcMs,
      Value<String?> outcomeCode,
      Value<String?> reasonCode,
      Value<bool?> opportunityExpired,
      Value<String?> attemptReservationStatus,
      Value<int?> attemptCount,
      Value<int?> eligiblePendingTaskCount,
      Value<String?> contentProviderId,
      Value<String?> contentCategory,
      Value<int?> durationMs,
      Value<String?> errorType,
      Value<int> rowid,
    });

class $$ReminderExecutionEventsTableFilterComposer
    extends Composer<_$AppDatabase, $ReminderExecutionEventsTable> {
  $$ReminderExecutionEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get executionId => $composableBuilder(
    column: $table.executionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opportunityKey => $composableBuilder(
    column: $table.opportunityKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get occurredAtUtcMs => $composableBuilder(
    column: $table.occurredAtUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localDateKey => $composableBuilder(
    column: $table.localDateKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get windowId => $composableBuilder(
    column: $table.windowId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scheduledStartUtcMs => $composableBuilder(
    column: $table.scheduledStartUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get originalExpiryUtcMs => $composableBuilder(
    column: $table.originalExpiryUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get catchUpUntilUtcMs => $composableBuilder(
    column: $table.catchUpUntilUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get evaluationAtUtcMs => $composableBuilder(
    column: $table.evaluationAtUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outcomeCode => $composableBuilder(
    column: $table.outcomeCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reasonCode => $composableBuilder(
    column: $table.reasonCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get opportunityExpired => $composableBuilder(
    column: $table.opportunityExpired,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attemptReservationStatus => $composableBuilder(
    column: $table.attemptReservationStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eligiblePendingTaskCount => $composableBuilder(
    column: $table.eligiblePendingTaskCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentProviderId => $composableBuilder(
    column: $table.contentProviderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentCategory => $composableBuilder(
    column: $table.contentCategory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorType => $composableBuilder(
    column: $table.errorType,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReminderExecutionEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReminderExecutionEventsTable> {
  $$ReminderExecutionEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get executionId => $composableBuilder(
    column: $table.executionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opportunityKey => $composableBuilder(
    column: $table.opportunityKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get occurredAtUtcMs => $composableBuilder(
    column: $table.occurredAtUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localDateKey => $composableBuilder(
    column: $table.localDateKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get windowId => $composableBuilder(
    column: $table.windowId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scheduledStartUtcMs => $composableBuilder(
    column: $table.scheduledStartUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get originalExpiryUtcMs => $composableBuilder(
    column: $table.originalExpiryUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get catchUpUntilUtcMs => $composableBuilder(
    column: $table.catchUpUntilUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get evaluationAtUtcMs => $composableBuilder(
    column: $table.evaluationAtUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outcomeCode => $composableBuilder(
    column: $table.outcomeCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reasonCode => $composableBuilder(
    column: $table.reasonCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get opportunityExpired => $composableBuilder(
    column: $table.opportunityExpired,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attemptReservationStatus => $composableBuilder(
    column: $table.attemptReservationStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eligiblePendingTaskCount => $composableBuilder(
    column: $table.eligiblePendingTaskCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentProviderId => $composableBuilder(
    column: $table.contentProviderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentCategory => $composableBuilder(
    column: $table.contentCategory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorType => $composableBuilder(
    column: $table.errorType,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReminderExecutionEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReminderExecutionEventsTable> {
  $$ReminderExecutionEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<String> get executionId => $composableBuilder(
    column: $table.executionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get opportunityKey => $composableBuilder(
    column: $table.opportunityKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get eventType =>
      $composableBuilder(column: $table.eventType, builder: (column) => column);

  GeneratedColumn<int> get occurredAtUtcMs => $composableBuilder(
    column: $table.occurredAtUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localDateKey => $composableBuilder(
    column: $table.localDateKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get windowId =>
      $composableBuilder(column: $table.windowId, builder: (column) => column);

  GeneratedColumn<int> get scheduledStartUtcMs => $composableBuilder(
    column: $table.scheduledStartUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get originalExpiryUtcMs => $composableBuilder(
    column: $table.originalExpiryUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get catchUpUntilUtcMs => $composableBuilder(
    column: $table.catchUpUntilUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get evaluationAtUtcMs => $composableBuilder(
    column: $table.evaluationAtUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get outcomeCode => $composableBuilder(
    column: $table.outcomeCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reasonCode => $composableBuilder(
    column: $table.reasonCode,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get opportunityExpired => $composableBuilder(
    column: $table.opportunityExpired,
    builder: (column) => column,
  );

  GeneratedColumn<String> get attemptReservationStatus => $composableBuilder(
    column: $table.attemptReservationStatus,
    builder: (column) => column,
  );

  GeneratedColumn<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get eligiblePendingTaskCount => $composableBuilder(
    column: $table.eligiblePendingTaskCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contentProviderId => $composableBuilder(
    column: $table.contentProviderId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contentCategory => $composableBuilder(
    column: $table.contentCategory,
    builder: (column) => column,
  );

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get errorType =>
      $composableBuilder(column: $table.errorType, builder: (column) => column);
}

class $$ReminderExecutionEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReminderExecutionEventsTable,
          ReminderExecutionEvent,
          $$ReminderExecutionEventsTableFilterComposer,
          $$ReminderExecutionEventsTableOrderingComposer,
          $$ReminderExecutionEventsTableAnnotationComposer,
          $$ReminderExecutionEventsTableCreateCompanionBuilder,
          $$ReminderExecutionEventsTableUpdateCompanionBuilder,
          (
            ReminderExecutionEvent,
            BaseReferences<
              _$AppDatabase,
              $ReminderExecutionEventsTable,
              ReminderExecutionEvent
            >,
          ),
          ReminderExecutionEvent,
          PrefetchHooks Function()
        > {
  $$ReminderExecutionEventsTableTableManager(
    _$AppDatabase db,
    $ReminderExecutionEventsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReminderExecutionEventsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ReminderExecutionEventsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ReminderExecutionEventsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> eventId = const Value.absent(),
                Value<String?> executionId = const Value.absent(),
                Value<String> opportunityKey = const Value.absent(),
                Value<String> eventType = const Value.absent(),
                Value<int> occurredAtUtcMs = const Value.absent(),
                Value<String?> localDateKey = const Value.absent(),
                Value<String?> windowId = const Value.absent(),
                Value<int?> scheduledStartUtcMs = const Value.absent(),
                Value<int?> originalExpiryUtcMs = const Value.absent(),
                Value<int?> catchUpUntilUtcMs = const Value.absent(),
                Value<int?> evaluationAtUtcMs = const Value.absent(),
                Value<String?> outcomeCode = const Value.absent(),
                Value<String?> reasonCode = const Value.absent(),
                Value<bool?> opportunityExpired = const Value.absent(),
                Value<String?> attemptReservationStatus = const Value.absent(),
                Value<int?> attemptCount = const Value.absent(),
                Value<int?> eligiblePendingTaskCount = const Value.absent(),
                Value<String?> contentProviderId = const Value.absent(),
                Value<String?> contentCategory = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<String?> errorType = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReminderExecutionEventsCompanion(
                eventId: eventId,
                executionId: executionId,
                opportunityKey: opportunityKey,
                eventType: eventType,
                occurredAtUtcMs: occurredAtUtcMs,
                localDateKey: localDateKey,
                windowId: windowId,
                scheduledStartUtcMs: scheduledStartUtcMs,
                originalExpiryUtcMs: originalExpiryUtcMs,
                catchUpUntilUtcMs: catchUpUntilUtcMs,
                evaluationAtUtcMs: evaluationAtUtcMs,
                outcomeCode: outcomeCode,
                reasonCode: reasonCode,
                opportunityExpired: opportunityExpired,
                attemptReservationStatus: attemptReservationStatus,
                attemptCount: attemptCount,
                eligiblePendingTaskCount: eligiblePendingTaskCount,
                contentProviderId: contentProviderId,
                contentCategory: contentCategory,
                durationMs: durationMs,
                errorType: errorType,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String eventId,
                Value<String?> executionId = const Value.absent(),
                required String opportunityKey,
                required String eventType,
                required int occurredAtUtcMs,
                Value<String?> localDateKey = const Value.absent(),
                Value<String?> windowId = const Value.absent(),
                Value<int?> scheduledStartUtcMs = const Value.absent(),
                Value<int?> originalExpiryUtcMs = const Value.absent(),
                Value<int?> catchUpUntilUtcMs = const Value.absent(),
                Value<int?> evaluationAtUtcMs = const Value.absent(),
                Value<String?> outcomeCode = const Value.absent(),
                Value<String?> reasonCode = const Value.absent(),
                Value<bool?> opportunityExpired = const Value.absent(),
                Value<String?> attemptReservationStatus = const Value.absent(),
                Value<int?> attemptCount = const Value.absent(),
                Value<int?> eligiblePendingTaskCount = const Value.absent(),
                Value<String?> contentProviderId = const Value.absent(),
                Value<String?> contentCategory = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<String?> errorType = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReminderExecutionEventsCompanion.insert(
                eventId: eventId,
                executionId: executionId,
                opportunityKey: opportunityKey,
                eventType: eventType,
                occurredAtUtcMs: occurredAtUtcMs,
                localDateKey: localDateKey,
                windowId: windowId,
                scheduledStartUtcMs: scheduledStartUtcMs,
                originalExpiryUtcMs: originalExpiryUtcMs,
                catchUpUntilUtcMs: catchUpUntilUtcMs,
                evaluationAtUtcMs: evaluationAtUtcMs,
                outcomeCode: outcomeCode,
                reasonCode: reasonCode,
                opportunityExpired: opportunityExpired,
                attemptReservationStatus: attemptReservationStatus,
                attemptCount: attemptCount,
                eligiblePendingTaskCount: eligiblePendingTaskCount,
                contentProviderId: contentProviderId,
                contentCategory: contentCategory,
                durationMs: durationMs,
                errorType: errorType,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReminderExecutionEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReminderExecutionEventsTable,
      ReminderExecutionEvent,
      $$ReminderExecutionEventsTableFilterComposer,
      $$ReminderExecutionEventsTableOrderingComposer,
      $$ReminderExecutionEventsTableAnnotationComposer,
      $$ReminderExecutionEventsTableCreateCompanionBuilder,
      $$ReminderExecutionEventsTableUpdateCompanionBuilder,
      (
        ReminderExecutionEvent,
        BaseReferences<
          _$AppDatabase,
          $ReminderExecutionEventsTable,
          ReminderExecutionEvent
        >,
      ),
      ReminderExecutionEvent,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$GoalsTableTableManager get goals =>
      $$GoalsTableTableManager(_db, _db.goals);
  $$TasksTableTableManager get tasks =>
      $$TasksTableTableManager(_db, _db.tasks);
  $$GoalHistoryEventsTableTableManager get goalHistoryEvents =>
      $$GoalHistoryEventsTableTableManager(_db, _db.goalHistoryEvents);
  $$TaskHistoryEventsTableTableManager get taskHistoryEvents =>
      $$TaskHistoryEventsTableTableManager(_db, _db.taskHistoryEvents);
  $$ReminderPreferencesTableTableManager get reminderPreferences =>
      $$ReminderPreferencesTableTableManager(_db, _db.reminderPreferences);
  $$ReminderWindowPreferencesTableTableManager get reminderWindowPreferences =>
      $$ReminderWindowPreferencesTableTableManager(
        _db,
        _db.reminderWindowPreferences,
      );
  $$ReminderCheckInRecordsTableTableManager get reminderCheckInRecords =>
      $$ReminderCheckInRecordsTableTableManager(
        _db,
        _db.reminderCheckInRecords,
      );
  $$ReminderWorkAttemptsTableTableManager get reminderWorkAttempts =>
      $$ReminderWorkAttemptsTableTableManager(_db, _db.reminderWorkAttempts);
  $$ReminderExecutionEventsTableTableManager get reminderExecutionEvents =>
      $$ReminderExecutionEventsTableTableManager(
        _db,
        _db.reminderExecutionEvents,
      );
}
