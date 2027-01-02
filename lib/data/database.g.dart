// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $IngredientsTable extends Ingredients
    with TableInfo<$IngredientsTable, IngredientRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IngredientsTable(this.attachedDatabase, [this._alias]);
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
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _defaultUnitMeta = const VerificationMeta(
    'defaultUnit',
  );
  @override
  late final GeneratedColumn<String> defaultUnit = GeneratedColumn<String>(
    'default_unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('g'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, defaultUnit];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ingredient';
  @override
  VerificationContext validateIntegrity(
    Insertable<IngredientRow> instance, {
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
    if (data.containsKey('default_unit')) {
      context.handle(
        _defaultUnitMeta,
        defaultUnit.isAcceptableOrUnknown(
          data['default_unit']!,
          _defaultUnitMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IngredientRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IngredientRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      defaultUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_unit'],
      )!,
    );
  }

  @override
  $IngredientsTable createAlias(String alias) {
    return $IngredientsTable(attachedDatabase, alias);
  }
}

class IngredientRow extends DataClass implements Insertable<IngredientRow> {
  final int id;
  final String name;

  /// 'g' | 'ml' | 'pcs'
  final String defaultUnit;
  const IngredientRow({
    required this.id,
    required this.name,
    required this.defaultUnit,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['default_unit'] = Variable<String>(defaultUnit);
    return map;
  }

  IngredientsCompanion toCompanion(bool nullToAbsent) {
    return IngredientsCompanion(
      id: Value(id),
      name: Value(name),
      defaultUnit: Value(defaultUnit),
    );
  }

  factory IngredientRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IngredientRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      defaultUnit: serializer.fromJson<String>(json['defaultUnit']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'defaultUnit': serializer.toJson<String>(defaultUnit),
    };
  }

  IngredientRow copyWith({int? id, String? name, String? defaultUnit}) =>
      IngredientRow(
        id: id ?? this.id,
        name: name ?? this.name,
        defaultUnit: defaultUnit ?? this.defaultUnit,
      );
  IngredientRow copyWithCompanion(IngredientsCompanion data) {
    return IngredientRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      defaultUnit: data.defaultUnit.present
          ? data.defaultUnit.value
          : this.defaultUnit,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IngredientRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('defaultUnit: $defaultUnit')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, defaultUnit);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IngredientRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.defaultUnit == this.defaultUnit);
}

class IngredientsCompanion extends UpdateCompanion<IngredientRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> defaultUnit;
  const IngredientsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.defaultUnit = const Value.absent(),
  });
  IngredientsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.defaultUnit = const Value.absent(),
  }) : name = Value(name);
  static Insertable<IngredientRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? defaultUnit,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (defaultUnit != null) 'default_unit': defaultUnit,
    });
  }

  IngredientsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? defaultUnit,
  }) {
    return IngredientsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      defaultUnit: defaultUnit ?? this.defaultUnit,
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
    if (defaultUnit.present) {
      map['default_unit'] = Variable<String>(defaultUnit.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IngredientsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('defaultUnit: $defaultUnit')
          ..write(')'))
        .toString();
  }
}

class $RecipeVersionsTable extends RecipeVersions
    with TableInfo<$RecipeVersionsTable, VersionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecipeVersionsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _recipeIdMeta = const VerificationMeta(
    'recipeId',
  );
  @override
  late final GeneratedColumn<int> recipeId = GeneratedColumn<int>(
    'recipe_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES recipe (id)',
    ),
  );
  static const VerificationMeta _branchIdMeta = const VerificationMeta(
    'branchId',
  );
  @override
  late final GeneratedColumn<int> branchId = GeneratedColumn<int>(
    'branch_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES branch (id)',
    ),
  );
  static const VerificationMeta _parentVersionIdMeta = const VerificationMeta(
    'parentVersionId',
  );
  @override
  late final GeneratedColumn<int> parentVersionId = GeneratedColumn<int>(
    'parent_version_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES recipe_version (id)',
    ),
  );
  static const VerificationMeta _basedOnVersionIdMeta = const VerificationMeta(
    'basedOnVersionId',
  );
  @override
  late final GeneratedColumn<int> basedOnVersionId = GeneratedColumn<int>(
    'based_on_version_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES recipe_version (id)',
    ),
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  @override
  late final GeneratedColumn<int> number = GeneratedColumn<int>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageMeta = const VerificationMeta(
    'message',
  );
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
    'message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    recipeId,
    branchId,
    parentVersionId,
    basedOnVersionId,
    number,
    message,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recipe_version';
  @override
  VerificationContext validateIntegrity(
    Insertable<VersionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('recipe_id')) {
      context.handle(
        _recipeIdMeta,
        recipeId.isAcceptableOrUnknown(data['recipe_id']!, _recipeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_recipeIdMeta);
    }
    if (data.containsKey('branch_id')) {
      context.handle(
        _branchIdMeta,
        branchId.isAcceptableOrUnknown(data['branch_id']!, _branchIdMeta),
      );
    } else if (isInserting) {
      context.missing(_branchIdMeta);
    }
    if (data.containsKey('parent_version_id')) {
      context.handle(
        _parentVersionIdMeta,
        parentVersionId.isAcceptableOrUnknown(
          data['parent_version_id']!,
          _parentVersionIdMeta,
        ),
      );
    }
    if (data.containsKey('based_on_version_id')) {
      context.handle(
        _basedOnVersionIdMeta,
        basedOnVersionId.isAcceptableOrUnknown(
          data['based_on_version_id']!,
          _basedOnVersionIdMeta,
        ),
      );
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('message')) {
      context.handle(
        _messageMeta,
        message.isAcceptableOrUnknown(data['message']!, _messageMeta),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {recipeId, number},
  ];
  @override
  VersionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VersionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      recipeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recipe_id'],
      )!,
      branchId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}branch_id'],
      )!,
      parentVersionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}parent_version_id'],
      ),
      basedOnVersionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}based_on_version_id'],
      ),
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}number'],
      )!,
      message: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $RecipeVersionsTable createAlias(String alias) {
    return $RecipeVersionsTable(attachedDatabase, alias);
  }
}

class VersionRow extends DataClass implements Insertable<VersionRow> {
  final int id;
  final int recipeId;
  final int branchId;

  /// Previous version (history).
  final int? parentVersionId;

  /// Parent recipe's version this is built on; NULL for a master.
  final int? basedOnVersionId;

  /// v1, v2... per recipe.
  final int number;
  final String? message;
  final int createdAt;
  const VersionRow({
    required this.id,
    required this.recipeId,
    required this.branchId,
    this.parentVersionId,
    this.basedOnVersionId,
    required this.number,
    this.message,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['recipe_id'] = Variable<int>(recipeId);
    map['branch_id'] = Variable<int>(branchId);
    if (!nullToAbsent || parentVersionId != null) {
      map['parent_version_id'] = Variable<int>(parentVersionId);
    }
    if (!nullToAbsent || basedOnVersionId != null) {
      map['based_on_version_id'] = Variable<int>(basedOnVersionId);
    }
    map['number'] = Variable<int>(number);
    if (!nullToAbsent || message != null) {
      map['message'] = Variable<String>(message);
    }
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  RecipeVersionsCompanion toCompanion(bool nullToAbsent) {
    return RecipeVersionsCompanion(
      id: Value(id),
      recipeId: Value(recipeId),
      branchId: Value(branchId),
      parentVersionId: parentVersionId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentVersionId),
      basedOnVersionId: basedOnVersionId == null && nullToAbsent
          ? const Value.absent()
          : Value(basedOnVersionId),
      number: Value(number),
      message: message == null && nullToAbsent
          ? const Value.absent()
          : Value(message),
      createdAt: Value(createdAt),
    );
  }

  factory VersionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VersionRow(
      id: serializer.fromJson<int>(json['id']),
      recipeId: serializer.fromJson<int>(json['recipeId']),
      branchId: serializer.fromJson<int>(json['branchId']),
      parentVersionId: serializer.fromJson<int?>(json['parentVersionId']),
      basedOnVersionId: serializer.fromJson<int?>(json['basedOnVersionId']),
      number: serializer.fromJson<int>(json['number']),
      message: serializer.fromJson<String?>(json['message']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'recipeId': serializer.toJson<int>(recipeId),
      'branchId': serializer.toJson<int>(branchId),
      'parentVersionId': serializer.toJson<int?>(parentVersionId),
      'basedOnVersionId': serializer.toJson<int?>(basedOnVersionId),
      'number': serializer.toJson<int>(number),
      'message': serializer.toJson<String?>(message),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  VersionRow copyWith({
    int? id,
    int? recipeId,
    int? branchId,
    Value<int?> parentVersionId = const Value.absent(),
    Value<int?> basedOnVersionId = const Value.absent(),
    int? number,
    Value<String?> message = const Value.absent(),
    int? createdAt,
  }) => VersionRow(
    id: id ?? this.id,
    recipeId: recipeId ?? this.recipeId,
    branchId: branchId ?? this.branchId,
    parentVersionId: parentVersionId.present
        ? parentVersionId.value
        : this.parentVersionId,
    basedOnVersionId: basedOnVersionId.present
        ? basedOnVersionId.value
        : this.basedOnVersionId,
    number: number ?? this.number,
    message: message.present ? message.value : this.message,
    createdAt: createdAt ?? this.createdAt,
  );
  VersionRow copyWithCompanion(RecipeVersionsCompanion data) {
    return VersionRow(
      id: data.id.present ? data.id.value : this.id,
      recipeId: data.recipeId.present ? data.recipeId.value : this.recipeId,
      branchId: data.branchId.present ? data.branchId.value : this.branchId,
      parentVersionId: data.parentVersionId.present
          ? data.parentVersionId.value
          : this.parentVersionId,
      basedOnVersionId: data.basedOnVersionId.present
          ? data.basedOnVersionId.value
          : this.basedOnVersionId,
      number: data.number.present ? data.number.value : this.number,
      message: data.message.present ? data.message.value : this.message,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VersionRow(')
          ..write('id: $id, ')
          ..write('recipeId: $recipeId, ')
          ..write('branchId: $branchId, ')
          ..write('parentVersionId: $parentVersionId, ')
          ..write('basedOnVersionId: $basedOnVersionId, ')
          ..write('number: $number, ')
          ..write('message: $message, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    recipeId,
    branchId,
    parentVersionId,
    basedOnVersionId,
    number,
    message,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VersionRow &&
          other.id == this.id &&
          other.recipeId == this.recipeId &&
          other.branchId == this.branchId &&
          other.parentVersionId == this.parentVersionId &&
          other.basedOnVersionId == this.basedOnVersionId &&
          other.number == this.number &&
          other.message == this.message &&
          other.createdAt == this.createdAt);
}

class RecipeVersionsCompanion extends UpdateCompanion<VersionRow> {
  final Value<int> id;
  final Value<int> recipeId;
  final Value<int> branchId;
  final Value<int?> parentVersionId;
  final Value<int?> basedOnVersionId;
  final Value<int> number;
  final Value<String?> message;
  final Value<int> createdAt;
  const RecipeVersionsCompanion({
    this.id = const Value.absent(),
    this.recipeId = const Value.absent(),
    this.branchId = const Value.absent(),
    this.parentVersionId = const Value.absent(),
    this.basedOnVersionId = const Value.absent(),
    this.number = const Value.absent(),
    this.message = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  RecipeVersionsCompanion.insert({
    this.id = const Value.absent(),
    required int recipeId,
    required int branchId,
    this.parentVersionId = const Value.absent(),
    this.basedOnVersionId = const Value.absent(),
    required int number,
    this.message = const Value.absent(),
    required int createdAt,
  }) : recipeId = Value(recipeId),
       branchId = Value(branchId),
       number = Value(number),
       createdAt = Value(createdAt);
  static Insertable<VersionRow> custom({
    Expression<int>? id,
    Expression<int>? recipeId,
    Expression<int>? branchId,
    Expression<int>? parentVersionId,
    Expression<int>? basedOnVersionId,
    Expression<int>? number,
    Expression<String>? message,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (recipeId != null) 'recipe_id': recipeId,
      if (branchId != null) 'branch_id': branchId,
      if (parentVersionId != null) 'parent_version_id': parentVersionId,
      if (basedOnVersionId != null) 'based_on_version_id': basedOnVersionId,
      if (number != null) 'number': number,
      if (message != null) 'message': message,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  RecipeVersionsCompanion copyWith({
    Value<int>? id,
    Value<int>? recipeId,
    Value<int>? branchId,
    Value<int?>? parentVersionId,
    Value<int?>? basedOnVersionId,
    Value<int>? number,
    Value<String?>? message,
    Value<int>? createdAt,
  }) {
    return RecipeVersionsCompanion(
      id: id ?? this.id,
      recipeId: recipeId ?? this.recipeId,
      branchId: branchId ?? this.branchId,
      parentVersionId: parentVersionId ?? this.parentVersionId,
      basedOnVersionId: basedOnVersionId ?? this.basedOnVersionId,
      number: number ?? this.number,
      message: message ?? this.message,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (recipeId.present) {
      map['recipe_id'] = Variable<int>(recipeId.value);
    }
    if (branchId.present) {
      map['branch_id'] = Variable<int>(branchId.value);
    }
    if (parentVersionId.present) {
      map['parent_version_id'] = Variable<int>(parentVersionId.value);
    }
    if (basedOnVersionId.present) {
      map['based_on_version_id'] = Variable<int>(basedOnVersionId.value);
    }
    if (number.present) {
      map['number'] = Variable<int>(number.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecipeVersionsCompanion(')
          ..write('id: $id, ')
          ..write('recipeId: $recipeId, ')
          ..write('branchId: $branchId, ')
          ..write('parentVersionId: $parentVersionId, ')
          ..write('basedOnVersionId: $basedOnVersionId, ')
          ..write('number: $number, ')
          ..write('message: $message, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $BranchesTable extends Branches
    with TableInfo<$BranchesTable, BranchRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BranchesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _recipeIdMeta = const VerificationMeta(
    'recipeId',
  );
  @override
  late final GeneratedColumn<int> recipeId = GeneratedColumn<int>(
    'recipe_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES recipe (id)',
    ),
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
  static const VerificationMeta _headVersionIdMeta = const VerificationMeta(
    'headVersionId',
  );
  @override
  late final GeneratedColumn<int> headVersionId = GeneratedColumn<int>(
    'head_version_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES recipe_version (id)',
    ),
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
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    recipeId,
    name,
    headVersionId,
    status,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'branch';
  @override
  VerificationContext validateIntegrity(
    Insertable<BranchRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('recipe_id')) {
      context.handle(
        _recipeIdMeta,
        recipeId.isAcceptableOrUnknown(data['recipe_id']!, _recipeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_recipeIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('head_version_id')) {
      context.handle(
        _headVersionIdMeta,
        headVersionId.isAcceptableOrUnknown(
          data['head_version_id']!,
          _headVersionIdMeta,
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
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {recipeId, name},
  ];
  @override
  BranchRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BranchRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      recipeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recipe_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      headVersionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}head_version_id'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $BranchesTable createAlias(String alias) {
    return $BranchesTable(attachedDatabase, alias);
  }
}

class BranchRow extends DataClass implements Insertable<BranchRow> {
  final int id;
  final int recipeId;
  final String name;
  final int? headVersionId;

  /// 'active' | 'promoted' | 'abandoned'
  final String status;
  final int createdAt;
  const BranchRow({
    required this.id,
    required this.recipeId,
    required this.name,
    this.headVersionId,
    required this.status,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['recipe_id'] = Variable<int>(recipeId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || headVersionId != null) {
      map['head_version_id'] = Variable<int>(headVersionId);
    }
    map['status'] = Variable<String>(status);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  BranchesCompanion toCompanion(bool nullToAbsent) {
    return BranchesCompanion(
      id: Value(id),
      recipeId: Value(recipeId),
      name: Value(name),
      headVersionId: headVersionId == null && nullToAbsent
          ? const Value.absent()
          : Value(headVersionId),
      status: Value(status),
      createdAt: Value(createdAt),
    );
  }

  factory BranchRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BranchRow(
      id: serializer.fromJson<int>(json['id']),
      recipeId: serializer.fromJson<int>(json['recipeId']),
      name: serializer.fromJson<String>(json['name']),
      headVersionId: serializer.fromJson<int?>(json['headVersionId']),
      status: serializer.fromJson<String>(json['status']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'recipeId': serializer.toJson<int>(recipeId),
      'name': serializer.toJson<String>(name),
      'headVersionId': serializer.toJson<int?>(headVersionId),
      'status': serializer.toJson<String>(status),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  BranchRow copyWith({
    int? id,
    int? recipeId,
    String? name,
    Value<int?> headVersionId = const Value.absent(),
    String? status,
    int? createdAt,
  }) => BranchRow(
    id: id ?? this.id,
    recipeId: recipeId ?? this.recipeId,
    name: name ?? this.name,
    headVersionId: headVersionId.present
        ? headVersionId.value
        : this.headVersionId,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
  );
  BranchRow copyWithCompanion(BranchesCompanion data) {
    return BranchRow(
      id: data.id.present ? data.id.value : this.id,
      recipeId: data.recipeId.present ? data.recipeId.value : this.recipeId,
      name: data.name.present ? data.name.value : this.name,
      headVersionId: data.headVersionId.present
          ? data.headVersionId.value
          : this.headVersionId,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BranchRow(')
          ..write('id: $id, ')
          ..write('recipeId: $recipeId, ')
          ..write('name: $name, ')
          ..write('headVersionId: $headVersionId, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, recipeId, name, headVersionId, status, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BranchRow &&
          other.id == this.id &&
          other.recipeId == this.recipeId &&
          other.name == this.name &&
          other.headVersionId == this.headVersionId &&
          other.status == this.status &&
          other.createdAt == this.createdAt);
}

class BranchesCompanion extends UpdateCompanion<BranchRow> {
  final Value<int> id;
  final Value<int> recipeId;
  final Value<String> name;
  final Value<int?> headVersionId;
  final Value<String> status;
  final Value<int> createdAt;
  const BranchesCompanion({
    this.id = const Value.absent(),
    this.recipeId = const Value.absent(),
    this.name = const Value.absent(),
    this.headVersionId = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  BranchesCompanion.insert({
    this.id = const Value.absent(),
    required int recipeId,
    required String name,
    this.headVersionId = const Value.absent(),
    this.status = const Value.absent(),
    required int createdAt,
  }) : recipeId = Value(recipeId),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<BranchRow> custom({
    Expression<int>? id,
    Expression<int>? recipeId,
    Expression<String>? name,
    Expression<int>? headVersionId,
    Expression<String>? status,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (recipeId != null) 'recipe_id': recipeId,
      if (name != null) 'name': name,
      if (headVersionId != null) 'head_version_id': headVersionId,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  BranchesCompanion copyWith({
    Value<int>? id,
    Value<int>? recipeId,
    Value<String>? name,
    Value<int?>? headVersionId,
    Value<String>? status,
    Value<int>? createdAt,
  }) {
    return BranchesCompanion(
      id: id ?? this.id,
      recipeId: recipeId ?? this.recipeId,
      name: name ?? this.name,
      headVersionId: headVersionId ?? this.headVersionId,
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
    if (recipeId.present) {
      map['recipe_id'] = Variable<int>(recipeId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (headVersionId.present) {
      map['head_version_id'] = Variable<int>(headVersionId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BranchesCompanion(')
          ..write('id: $id, ')
          ..write('recipeId: $recipeId, ')
          ..write('name: $name, ')
          ..write('headVersionId: $headVersionId, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $RecipesTable extends Recipes with TableInfo<$RecipesTable, RecipeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecipesTable(this.attachedDatabase, [this._alias]);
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
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentRecipeIdMeta = const VerificationMeta(
    'parentRecipeId',
  );
  @override
  late final GeneratedColumn<int> parentRecipeId = GeneratedColumn<int>(
    'parent_recipe_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES recipe (id)',
    ),
  );
  static const VerificationMeta _mainBranchIdMeta = const VerificationMeta(
    'mainBranchId',
  );
  @override
  late final GeneratedColumn<int> mainBranchId = GeneratedColumn<int>(
    'main_branch_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES branch (id)',
    ),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
  static const VerificationMeta _caloriesMeta = const VerificationMeta(
    'calories',
  );
  @override
  late final GeneratedColumn<int> calories = GeneratedColumn<int>(
    'calories',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _proteinMeta = const VerificationMeta(
    'protein',
  );
  @override
  late final GeneratedColumn<double> protein = GeneratedColumn<double>(
    'protein',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _favouriteMeta = const VerificationMeta(
    'favourite',
  );
  @override
  late final GeneratedColumn<bool> favourite = GeneratedColumn<bool>(
    'favourite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("favourite" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _rejectedParentVersionIdMeta =
      const VerificationMeta('rejectedParentVersionId');
  @override
  late final GeneratedColumn<int> rejectedParentVersionId =
      GeneratedColumn<int>(
        'rejected_parent_version_id',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _sourceLinkMeta = const VerificationMeta(
    'sourceLink',
  );
  @override
  late final GeneratedColumn<String> sourceLink = GeneratedColumn<String>(
    'source_link',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    parentRecipeId,
    mainBranchId,
    createdAt,
    archived,
    description,
    calories,
    protein,
    category,
    favourite,
    rejectedParentVersionId,
    sourceLink,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recipe';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecipeRow> instance, {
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
    if (data.containsKey('parent_recipe_id')) {
      context.handle(
        _parentRecipeIdMeta,
        parentRecipeId.isAcceptableOrUnknown(
          data['parent_recipe_id']!,
          _parentRecipeIdMeta,
        ),
      );
    }
    if (data.containsKey('main_branch_id')) {
      context.handle(
        _mainBranchIdMeta,
        mainBranchId.isAcceptableOrUnknown(
          data['main_branch_id']!,
          _mainBranchIdMeta,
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
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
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
    if (data.containsKey('calories')) {
      context.handle(
        _caloriesMeta,
        calories.isAcceptableOrUnknown(data['calories']!, _caloriesMeta),
      );
    }
    if (data.containsKey('protein')) {
      context.handle(
        _proteinMeta,
        protein.isAcceptableOrUnknown(data['protein']!, _proteinMeta),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('favourite')) {
      context.handle(
        _favouriteMeta,
        favourite.isAcceptableOrUnknown(data['favourite']!, _favouriteMeta),
      );
    }
    if (data.containsKey('rejected_parent_version_id')) {
      context.handle(
        _rejectedParentVersionIdMeta,
        rejectedParentVersionId.isAcceptableOrUnknown(
          data['rejected_parent_version_id']!,
          _rejectedParentVersionIdMeta,
        ),
      );
    }
    if (data.containsKey('source_link')) {
      context.handle(
        _sourceLinkMeta,
        sourceLink.isAcceptableOrUnknown(data['source_link']!, _sourceLinkMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecipeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecipeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      parentRecipeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}parent_recipe_id'],
      ),
      mainBranchId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}main_branch_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      calories: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}calories'],
      ),
      protein: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}protein'],
      ),
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      ),
      favourite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}favourite'],
      )!,
      rejectedParentVersionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rejected_parent_version_id'],
      ),
      sourceLink: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_link'],
      ),
    );
  }

  @override
  $RecipesTable createAlias(String alias) {
    return $RecipesTable(attachedDatabase, alias);
  }
}

class RecipeRow extends DataClass implements Insertable<RecipeRow> {
  final int id;
  final String name;

  /// NULL = master.
  final int? parentRecipeId;
  final int? mainBranchId;
  final int createdAt;
  final bool archived;

  /// One-line summary shown under the name. Added in schema 2.
  final String? description;

  /// Calories (kcal) in one serving. Added in schema 3.
  final int? calories;

  /// Protein in grams in one serving. Added in schema 3.
  final double? protein;

  /// [RecipeCategory] name; set on masters only. Added in schema 5.
  final String? category;

  /// Starred on the home screen (masters and variations). Added in schema 7.
  final bool favourite;

  /// The parent's main version whose update the user rejected: while the
  /// parent's main head is this version, the recipe is not Behind. Plain
  /// integer (no foreign key) so it can be dropped in migration tests. Added
  /// in schema 8.
  final int? rejectedParentVersionId;

  /// Web address the idea came from, e.g. an Instagram post; set on masters
  /// only. Added in schema 9 (see the note on 9 to 11 in `database.dart`).
  final String? sourceLink;
  const RecipeRow({
    required this.id,
    required this.name,
    this.parentRecipeId,
    this.mainBranchId,
    required this.createdAt,
    required this.archived,
    this.description,
    this.calories,
    this.protein,
    this.category,
    required this.favourite,
    this.rejectedParentVersionId,
    this.sourceLink,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || parentRecipeId != null) {
      map['parent_recipe_id'] = Variable<int>(parentRecipeId);
    }
    if (!nullToAbsent || mainBranchId != null) {
      map['main_branch_id'] = Variable<int>(mainBranchId);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['archived'] = Variable<bool>(archived);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || calories != null) {
      map['calories'] = Variable<int>(calories);
    }
    if (!nullToAbsent || protein != null) {
      map['protein'] = Variable<double>(protein);
    }
    if (!nullToAbsent || category != null) {
      map['category'] = Variable<String>(category);
    }
    map['favourite'] = Variable<bool>(favourite);
    if (!nullToAbsent || rejectedParentVersionId != null) {
      map['rejected_parent_version_id'] = Variable<int>(
        rejectedParentVersionId,
      );
    }
    if (!nullToAbsent || sourceLink != null) {
      map['source_link'] = Variable<String>(sourceLink);
    }
    return map;
  }

  RecipesCompanion toCompanion(bool nullToAbsent) {
    return RecipesCompanion(
      id: Value(id),
      name: Value(name),
      parentRecipeId: parentRecipeId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentRecipeId),
      mainBranchId: mainBranchId == null && nullToAbsent
          ? const Value.absent()
          : Value(mainBranchId),
      createdAt: Value(createdAt),
      archived: Value(archived),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      calories: calories == null && nullToAbsent
          ? const Value.absent()
          : Value(calories),
      protein: protein == null && nullToAbsent
          ? const Value.absent()
          : Value(protein),
      category: category == null && nullToAbsent
          ? const Value.absent()
          : Value(category),
      favourite: Value(favourite),
      rejectedParentVersionId: rejectedParentVersionId == null && nullToAbsent
          ? const Value.absent()
          : Value(rejectedParentVersionId),
      sourceLink: sourceLink == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceLink),
    );
  }

  factory RecipeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecipeRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      parentRecipeId: serializer.fromJson<int?>(json['parentRecipeId']),
      mainBranchId: serializer.fromJson<int?>(json['mainBranchId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      archived: serializer.fromJson<bool>(json['archived']),
      description: serializer.fromJson<String?>(json['description']),
      calories: serializer.fromJson<int?>(json['calories']),
      protein: serializer.fromJson<double?>(json['protein']),
      category: serializer.fromJson<String?>(json['category']),
      favourite: serializer.fromJson<bool>(json['favourite']),
      rejectedParentVersionId: serializer.fromJson<int?>(
        json['rejectedParentVersionId'],
      ),
      sourceLink: serializer.fromJson<String?>(json['sourceLink']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'parentRecipeId': serializer.toJson<int?>(parentRecipeId),
      'mainBranchId': serializer.toJson<int?>(mainBranchId),
      'createdAt': serializer.toJson<int>(createdAt),
      'archived': serializer.toJson<bool>(archived),
      'description': serializer.toJson<String?>(description),
      'calories': serializer.toJson<int?>(calories),
      'protein': serializer.toJson<double?>(protein),
      'category': serializer.toJson<String?>(category),
      'favourite': serializer.toJson<bool>(favourite),
      'rejectedParentVersionId': serializer.toJson<int?>(
        rejectedParentVersionId,
      ),
      'sourceLink': serializer.toJson<String?>(sourceLink),
    };
  }

  RecipeRow copyWith({
    int? id,
    String? name,
    Value<int?> parentRecipeId = const Value.absent(),
    Value<int?> mainBranchId = const Value.absent(),
    int? createdAt,
    bool? archived,
    Value<String?> description = const Value.absent(),
    Value<int?> calories = const Value.absent(),
    Value<double?> protein = const Value.absent(),
    Value<String?> category = const Value.absent(),
    bool? favourite,
    Value<int?> rejectedParentVersionId = const Value.absent(),
    Value<String?> sourceLink = const Value.absent(),
  }) => RecipeRow(
    id: id ?? this.id,
    name: name ?? this.name,
    parentRecipeId: parentRecipeId.present
        ? parentRecipeId.value
        : this.parentRecipeId,
    mainBranchId: mainBranchId.present ? mainBranchId.value : this.mainBranchId,
    createdAt: createdAt ?? this.createdAt,
    archived: archived ?? this.archived,
    description: description.present ? description.value : this.description,
    calories: calories.present ? calories.value : this.calories,
    protein: protein.present ? protein.value : this.protein,
    category: category.present ? category.value : this.category,
    favourite: favourite ?? this.favourite,
    rejectedParentVersionId: rejectedParentVersionId.present
        ? rejectedParentVersionId.value
        : this.rejectedParentVersionId,
    sourceLink: sourceLink.present ? sourceLink.value : this.sourceLink,
  );
  RecipeRow copyWithCompanion(RecipesCompanion data) {
    return RecipeRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      parentRecipeId: data.parentRecipeId.present
          ? data.parentRecipeId.value
          : this.parentRecipeId,
      mainBranchId: data.mainBranchId.present
          ? data.mainBranchId.value
          : this.mainBranchId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      archived: data.archived.present ? data.archived.value : this.archived,
      description: data.description.present
          ? data.description.value
          : this.description,
      calories: data.calories.present ? data.calories.value : this.calories,
      protein: data.protein.present ? data.protein.value : this.protein,
      category: data.category.present ? data.category.value : this.category,
      favourite: data.favourite.present ? data.favourite.value : this.favourite,
      rejectedParentVersionId: data.rejectedParentVersionId.present
          ? data.rejectedParentVersionId.value
          : this.rejectedParentVersionId,
      sourceLink: data.sourceLink.present
          ? data.sourceLink.value
          : this.sourceLink,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecipeRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('parentRecipeId: $parentRecipeId, ')
          ..write('mainBranchId: $mainBranchId, ')
          ..write('createdAt: $createdAt, ')
          ..write('archived: $archived, ')
          ..write('description: $description, ')
          ..write('calories: $calories, ')
          ..write('protein: $protein, ')
          ..write('category: $category, ')
          ..write('favourite: $favourite, ')
          ..write('rejectedParentVersionId: $rejectedParentVersionId, ')
          ..write('sourceLink: $sourceLink')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    parentRecipeId,
    mainBranchId,
    createdAt,
    archived,
    description,
    calories,
    protein,
    category,
    favourite,
    rejectedParentVersionId,
    sourceLink,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecipeRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.parentRecipeId == this.parentRecipeId &&
          other.mainBranchId == this.mainBranchId &&
          other.createdAt == this.createdAt &&
          other.archived == this.archived &&
          other.description == this.description &&
          other.calories == this.calories &&
          other.protein == this.protein &&
          other.category == this.category &&
          other.favourite == this.favourite &&
          other.rejectedParentVersionId == this.rejectedParentVersionId &&
          other.sourceLink == this.sourceLink);
}

class RecipesCompanion extends UpdateCompanion<RecipeRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<int?> parentRecipeId;
  final Value<int?> mainBranchId;
  final Value<int> createdAt;
  final Value<bool> archived;
  final Value<String?> description;
  final Value<int?> calories;
  final Value<double?> protein;
  final Value<String?> category;
  final Value<bool> favourite;
  final Value<int?> rejectedParentVersionId;
  final Value<String?> sourceLink;
  const RecipesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.parentRecipeId = const Value.absent(),
    this.mainBranchId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.archived = const Value.absent(),
    this.description = const Value.absent(),
    this.calories = const Value.absent(),
    this.protein = const Value.absent(),
    this.category = const Value.absent(),
    this.favourite = const Value.absent(),
    this.rejectedParentVersionId = const Value.absent(),
    this.sourceLink = const Value.absent(),
  });
  RecipesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.parentRecipeId = const Value.absent(),
    this.mainBranchId = const Value.absent(),
    required int createdAt,
    this.archived = const Value.absent(),
    this.description = const Value.absent(),
    this.calories = const Value.absent(),
    this.protein = const Value.absent(),
    this.category = const Value.absent(),
    this.favourite = const Value.absent(),
    this.rejectedParentVersionId = const Value.absent(),
    this.sourceLink = const Value.absent(),
  }) : name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<RecipeRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? parentRecipeId,
    Expression<int>? mainBranchId,
    Expression<int>? createdAt,
    Expression<bool>? archived,
    Expression<String>? description,
    Expression<int>? calories,
    Expression<double>? protein,
    Expression<String>? category,
    Expression<bool>? favourite,
    Expression<int>? rejectedParentVersionId,
    Expression<String>? sourceLink,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (parentRecipeId != null) 'parent_recipe_id': parentRecipeId,
      if (mainBranchId != null) 'main_branch_id': mainBranchId,
      if (createdAt != null) 'created_at': createdAt,
      if (archived != null) 'archived': archived,
      if (description != null) 'description': description,
      if (calories != null) 'calories': calories,
      if (protein != null) 'protein': protein,
      if (category != null) 'category': category,
      if (favourite != null) 'favourite': favourite,
      if (rejectedParentVersionId != null)
        'rejected_parent_version_id': rejectedParentVersionId,
      if (sourceLink != null) 'source_link': sourceLink,
    });
  }

  RecipesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int?>? parentRecipeId,
    Value<int?>? mainBranchId,
    Value<int>? createdAt,
    Value<bool>? archived,
    Value<String?>? description,
    Value<int?>? calories,
    Value<double?>? protein,
    Value<String?>? category,
    Value<bool>? favourite,
    Value<int?>? rejectedParentVersionId,
    Value<String?>? sourceLink,
  }) {
    return RecipesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      parentRecipeId: parentRecipeId ?? this.parentRecipeId,
      mainBranchId: mainBranchId ?? this.mainBranchId,
      createdAt: createdAt ?? this.createdAt,
      archived: archived ?? this.archived,
      description: description ?? this.description,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      category: category ?? this.category,
      favourite: favourite ?? this.favourite,
      rejectedParentVersionId:
          rejectedParentVersionId ?? this.rejectedParentVersionId,
      sourceLink: sourceLink ?? this.sourceLink,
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
    if (parentRecipeId.present) {
      map['parent_recipe_id'] = Variable<int>(parentRecipeId.value);
    }
    if (mainBranchId.present) {
      map['main_branch_id'] = Variable<int>(mainBranchId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (calories.present) {
      map['calories'] = Variable<int>(calories.value);
    }
    if (protein.present) {
      map['protein'] = Variable<double>(protein.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (favourite.present) {
      map['favourite'] = Variable<bool>(favourite.value);
    }
    if (rejectedParentVersionId.present) {
      map['rejected_parent_version_id'] = Variable<int>(
        rejectedParentVersionId.value,
      );
    }
    if (sourceLink.present) {
      map['source_link'] = Variable<String>(sourceLink.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecipesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('parentRecipeId: $parentRecipeId, ')
          ..write('mainBranchId: $mainBranchId, ')
          ..write('createdAt: $createdAt, ')
          ..write('archived: $archived, ')
          ..write('description: $description, ')
          ..write('calories: $calories, ')
          ..write('protein: $protein, ')
          ..write('category: $category, ')
          ..write('favourite: $favourite, ')
          ..write('rejectedParentVersionId: $rejectedParentVersionId, ')
          ..write('sourceLink: $sourceLink')
          ..write(')'))
        .toString();
  }
}

class $VersionLinesTable extends VersionLines
    with TableInfo<$VersionLinesTable, LineRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VersionLinesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _versionIdMeta = const VerificationMeta(
    'versionId',
  );
  @override
  late final GeneratedColumn<int> versionId = GeneratedColumn<int>(
    'version_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES recipe_version (id)',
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
  static const VerificationMeta _sectionMeta = const VerificationMeta(
    'section',
  );
  @override
  late final GeneratedColumn<String> section = GeneratedColumn<String>(
    'section',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('main'),
  );
  static const VerificationMeta _ingredientIdMeta = const VerificationMeta(
    'ingredientId',
  );
  @override
  late final GeneratedColumn<int> ingredientId = GeneratedColumn<int>(
    'ingredient_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES ingredient (id)',
    ),
  );
  static const VerificationMeta _opMeta = const VerificationMeta('op');
  @override
  late final GeneratedColumn<String> op = GeneratedColumn<String>(
    'op',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
    'amount',
    aliasedName,
    true,
    type: DriftSqlType.double,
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
  static const VerificationMeta _relativePctMeta = const VerificationMeta(
    'relativePct',
  );
  @override
  late final GeneratedColumn<double> relativePct = GeneratedColumn<double>(
    'relative_pct',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _replacesIngredientIdMeta =
      const VerificationMeta('replacesIngredientId');
  @override
  late final GeneratedColumn<int> replacesIngredientId = GeneratedColumn<int>(
    'replaces_ingredient_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES ingredient (id)',
    ),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    versionId,
    position,
    section,
    ingredientId,
    op,
    amount,
    unit,
    relativePct,
    replacesIngredientId,
    note,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'version_line';
  @override
  VerificationContext validateIntegrity(
    Insertable<LineRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('version_id')) {
      context.handle(
        _versionIdMeta,
        versionId.isAcceptableOrUnknown(data['version_id']!, _versionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_versionIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('section')) {
      context.handle(
        _sectionMeta,
        section.isAcceptableOrUnknown(data['section']!, _sectionMeta),
      );
    }
    if (data.containsKey('ingredient_id')) {
      context.handle(
        _ingredientIdMeta,
        ingredientId.isAcceptableOrUnknown(
          data['ingredient_id']!,
          _ingredientIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ingredientIdMeta);
    }
    if (data.containsKey('op')) {
      context.handle(_opMeta, op.isAcceptableOrUnknown(data['op']!, _opMeta));
    } else if (isInserting) {
      context.missing(_opMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    }
    if (data.containsKey('relative_pct')) {
      context.handle(
        _relativePctMeta,
        relativePct.isAcceptableOrUnknown(
          data['relative_pct']!,
          _relativePctMeta,
        ),
      );
    }
    if (data.containsKey('replaces_ingredient_id')) {
      context.handle(
        _replacesIngredientIdMeta,
        replacesIngredientId.isAcceptableOrUnknown(
          data['replaces_ingredient_id']!,
          _replacesIngredientIdMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LineRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LineRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      versionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      section: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}section'],
      )!,
      ingredientId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ingredient_id'],
      )!,
      op: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}amount'],
      ),
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      ),
      relativePct: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}relative_pct'],
      ),
      replacesIngredientId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}replaces_ingredient_id'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
    );
  }

  @override
  $VersionLinesTable createAlias(String alias) {
    return $VersionLinesTable(attachedDatabase, alias);
  }
}

class LineRow extends DataClass implements Insertable<LineRow> {
  final int id;
  final int versionId;
  final int position;
  final String section;
  final int ingredientId;

  /// 'base' | 'add' | 'remove' | 'replace' | 'set' | 'adjust'
  final String op;
  final double? amount;
  final String? unit;
  final double? relativePct;
  final int? replacesIngredientId;
  final String? note;
  const LineRow({
    required this.id,
    required this.versionId,
    required this.position,
    required this.section,
    required this.ingredientId,
    required this.op,
    this.amount,
    this.unit,
    this.relativePct,
    this.replacesIngredientId,
    this.note,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['version_id'] = Variable<int>(versionId);
    map['position'] = Variable<int>(position);
    map['section'] = Variable<String>(section);
    map['ingredient_id'] = Variable<int>(ingredientId);
    map['op'] = Variable<String>(op);
    if (!nullToAbsent || amount != null) {
      map['amount'] = Variable<double>(amount);
    }
    if (!nullToAbsent || unit != null) {
      map['unit'] = Variable<String>(unit);
    }
    if (!nullToAbsent || relativePct != null) {
      map['relative_pct'] = Variable<double>(relativePct);
    }
    if (!nullToAbsent || replacesIngredientId != null) {
      map['replaces_ingredient_id'] = Variable<int>(replacesIngredientId);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    return map;
  }

  VersionLinesCompanion toCompanion(bool nullToAbsent) {
    return VersionLinesCompanion(
      id: Value(id),
      versionId: Value(versionId),
      position: Value(position),
      section: Value(section),
      ingredientId: Value(ingredientId),
      op: Value(op),
      amount: amount == null && nullToAbsent
          ? const Value.absent()
          : Value(amount),
      unit: unit == null && nullToAbsent ? const Value.absent() : Value(unit),
      relativePct: relativePct == null && nullToAbsent
          ? const Value.absent()
          : Value(relativePct),
      replacesIngredientId: replacesIngredientId == null && nullToAbsent
          ? const Value.absent()
          : Value(replacesIngredientId),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
    );
  }

  factory LineRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LineRow(
      id: serializer.fromJson<int>(json['id']),
      versionId: serializer.fromJson<int>(json['versionId']),
      position: serializer.fromJson<int>(json['position']),
      section: serializer.fromJson<String>(json['section']),
      ingredientId: serializer.fromJson<int>(json['ingredientId']),
      op: serializer.fromJson<String>(json['op']),
      amount: serializer.fromJson<double?>(json['amount']),
      unit: serializer.fromJson<String?>(json['unit']),
      relativePct: serializer.fromJson<double?>(json['relativePct']),
      replacesIngredientId: serializer.fromJson<int?>(
        json['replacesIngredientId'],
      ),
      note: serializer.fromJson<String?>(json['note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'versionId': serializer.toJson<int>(versionId),
      'position': serializer.toJson<int>(position),
      'section': serializer.toJson<String>(section),
      'ingredientId': serializer.toJson<int>(ingredientId),
      'op': serializer.toJson<String>(op),
      'amount': serializer.toJson<double?>(amount),
      'unit': serializer.toJson<String?>(unit),
      'relativePct': serializer.toJson<double?>(relativePct),
      'replacesIngredientId': serializer.toJson<int?>(replacesIngredientId),
      'note': serializer.toJson<String?>(note),
    };
  }

  LineRow copyWith({
    int? id,
    int? versionId,
    int? position,
    String? section,
    int? ingredientId,
    String? op,
    Value<double?> amount = const Value.absent(),
    Value<String?> unit = const Value.absent(),
    Value<double?> relativePct = const Value.absent(),
    Value<int?> replacesIngredientId = const Value.absent(),
    Value<String?> note = const Value.absent(),
  }) => LineRow(
    id: id ?? this.id,
    versionId: versionId ?? this.versionId,
    position: position ?? this.position,
    section: section ?? this.section,
    ingredientId: ingredientId ?? this.ingredientId,
    op: op ?? this.op,
    amount: amount.present ? amount.value : this.amount,
    unit: unit.present ? unit.value : this.unit,
    relativePct: relativePct.present ? relativePct.value : this.relativePct,
    replacesIngredientId: replacesIngredientId.present
        ? replacesIngredientId.value
        : this.replacesIngredientId,
    note: note.present ? note.value : this.note,
  );
  LineRow copyWithCompanion(VersionLinesCompanion data) {
    return LineRow(
      id: data.id.present ? data.id.value : this.id,
      versionId: data.versionId.present ? data.versionId.value : this.versionId,
      position: data.position.present ? data.position.value : this.position,
      section: data.section.present ? data.section.value : this.section,
      ingredientId: data.ingredientId.present
          ? data.ingredientId.value
          : this.ingredientId,
      op: data.op.present ? data.op.value : this.op,
      amount: data.amount.present ? data.amount.value : this.amount,
      unit: data.unit.present ? data.unit.value : this.unit,
      relativePct: data.relativePct.present
          ? data.relativePct.value
          : this.relativePct,
      replacesIngredientId: data.replacesIngredientId.present
          ? data.replacesIngredientId.value
          : this.replacesIngredientId,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LineRow(')
          ..write('id: $id, ')
          ..write('versionId: $versionId, ')
          ..write('position: $position, ')
          ..write('section: $section, ')
          ..write('ingredientId: $ingredientId, ')
          ..write('op: $op, ')
          ..write('amount: $amount, ')
          ..write('unit: $unit, ')
          ..write('relativePct: $relativePct, ')
          ..write('replacesIngredientId: $replacesIngredientId, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    versionId,
    position,
    section,
    ingredientId,
    op,
    amount,
    unit,
    relativePct,
    replacesIngredientId,
    note,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LineRow &&
          other.id == this.id &&
          other.versionId == this.versionId &&
          other.position == this.position &&
          other.section == this.section &&
          other.ingredientId == this.ingredientId &&
          other.op == this.op &&
          other.amount == this.amount &&
          other.unit == this.unit &&
          other.relativePct == this.relativePct &&
          other.replacesIngredientId == this.replacesIngredientId &&
          other.note == this.note);
}

class VersionLinesCompanion extends UpdateCompanion<LineRow> {
  final Value<int> id;
  final Value<int> versionId;
  final Value<int> position;
  final Value<String> section;
  final Value<int> ingredientId;
  final Value<String> op;
  final Value<double?> amount;
  final Value<String?> unit;
  final Value<double?> relativePct;
  final Value<int?> replacesIngredientId;
  final Value<String?> note;
  const VersionLinesCompanion({
    this.id = const Value.absent(),
    this.versionId = const Value.absent(),
    this.position = const Value.absent(),
    this.section = const Value.absent(),
    this.ingredientId = const Value.absent(),
    this.op = const Value.absent(),
    this.amount = const Value.absent(),
    this.unit = const Value.absent(),
    this.relativePct = const Value.absent(),
    this.replacesIngredientId = const Value.absent(),
    this.note = const Value.absent(),
  });
  VersionLinesCompanion.insert({
    this.id = const Value.absent(),
    required int versionId,
    required int position,
    this.section = const Value.absent(),
    required int ingredientId,
    required String op,
    this.amount = const Value.absent(),
    this.unit = const Value.absent(),
    this.relativePct = const Value.absent(),
    this.replacesIngredientId = const Value.absent(),
    this.note = const Value.absent(),
  }) : versionId = Value(versionId),
       position = Value(position),
       ingredientId = Value(ingredientId),
       op = Value(op);
  static Insertable<LineRow> custom({
    Expression<int>? id,
    Expression<int>? versionId,
    Expression<int>? position,
    Expression<String>? section,
    Expression<int>? ingredientId,
    Expression<String>? op,
    Expression<double>? amount,
    Expression<String>? unit,
    Expression<double>? relativePct,
    Expression<int>? replacesIngredientId,
    Expression<String>? note,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (versionId != null) 'version_id': versionId,
      if (position != null) 'position': position,
      if (section != null) 'section': section,
      if (ingredientId != null) 'ingredient_id': ingredientId,
      if (op != null) 'op': op,
      if (amount != null) 'amount': amount,
      if (unit != null) 'unit': unit,
      if (relativePct != null) 'relative_pct': relativePct,
      if (replacesIngredientId != null)
        'replaces_ingredient_id': replacesIngredientId,
      if (note != null) 'note': note,
    });
  }

  VersionLinesCompanion copyWith({
    Value<int>? id,
    Value<int>? versionId,
    Value<int>? position,
    Value<String>? section,
    Value<int>? ingredientId,
    Value<String>? op,
    Value<double?>? amount,
    Value<String?>? unit,
    Value<double?>? relativePct,
    Value<int?>? replacesIngredientId,
    Value<String?>? note,
  }) {
    return VersionLinesCompanion(
      id: id ?? this.id,
      versionId: versionId ?? this.versionId,
      position: position ?? this.position,
      section: section ?? this.section,
      ingredientId: ingredientId ?? this.ingredientId,
      op: op ?? this.op,
      amount: amount ?? this.amount,
      unit: unit ?? this.unit,
      relativePct: relativePct ?? this.relativePct,
      replacesIngredientId: replacesIngredientId ?? this.replacesIngredientId,
      note: note ?? this.note,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (versionId.present) {
      map['version_id'] = Variable<int>(versionId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (section.present) {
      map['section'] = Variable<String>(section.value);
    }
    if (ingredientId.present) {
      map['ingredient_id'] = Variable<int>(ingredientId.value);
    }
    if (op.present) {
      map['op'] = Variable<String>(op.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (relativePct.present) {
      map['relative_pct'] = Variable<double>(relativePct.value);
    }
    if (replacesIngredientId.present) {
      map['replaces_ingredient_id'] = Variable<int>(replacesIngredientId.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VersionLinesCompanion(')
          ..write('id: $id, ')
          ..write('versionId: $versionId, ')
          ..write('position: $position, ')
          ..write('section: $section, ')
          ..write('ingredientId: $ingredientId, ')
          ..write('op: $op, ')
          ..write('amount: $amount, ')
          ..write('unit: $unit, ')
          ..write('relativePct: $relativePct, ')
          ..write('replacesIngredientId: $replacesIngredientId, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }
}

class $VersionStepsTable extends VersionSteps
    with TableInfo<$VersionStepsTable, StepRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VersionStepsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _versionIdMeta = const VerificationMeta(
    'versionId',
  );
  @override
  late final GeneratedColumn<int> versionId = GeneratedColumn<int>(
    'version_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES recipe_version (id)',
    ),
  );
  static const VerificationMeta _stepKeyMeta = const VerificationMeta(
    'stepKey',
  );
  @override
  late final GeneratedColumn<String> stepKey = GeneratedColumn<String>(
    'step_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _opMeta = const VerificationMeta('op');
  @override
  late final GeneratedColumn<String> op = GeneratedColumn<String>(
    'op',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _afterStepKeyMeta = const VerificationMeta(
    'afterStepKey',
  );
  @override
  late final GeneratedColumn<String> afterStepKey = GeneratedColumn<String>(
    'after_step_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    versionId,
    stepKey,
    op,
    body,
    afterStepKey,
    position,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'version_step';
  @override
  VerificationContext validateIntegrity(
    Insertable<StepRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('version_id')) {
      context.handle(
        _versionIdMeta,
        versionId.isAcceptableOrUnknown(data['version_id']!, _versionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_versionIdMeta);
    }
    if (data.containsKey('step_key')) {
      context.handle(
        _stepKeyMeta,
        stepKey.isAcceptableOrUnknown(data['step_key']!, _stepKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_stepKeyMeta);
    }
    if (data.containsKey('op')) {
      context.handle(_opMeta, op.isAcceptableOrUnknown(data['op']!, _opMeta));
    } else if (isInserting) {
      context.missing(_opMeta);
    }
    if (data.containsKey('text')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['text']!, _bodyMeta),
      );
    }
    if (data.containsKey('after_step_key')) {
      context.handle(
        _afterStepKeyMeta,
        afterStepKey.isAcceptableOrUnknown(
          data['after_step_key']!,
          _afterStepKeyMeta,
        ),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StepRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StepRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      versionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version_id'],
      )!,
      stepKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}step_key'],
      )!,
      op: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text'],
      ),
      afterStepKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}after_step_key'],
      ),
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $VersionStepsTable createAlias(String alias) {
    return $VersionStepsTable(attachedDatabase, alias);
  }
}

class StepRow extends DataClass implements Insertable<StepRow> {
  final int id;
  final int versionId;

  /// Stable id across versions and levels, e.g. 'melt-butter'.
  final String stepKey;

  /// 'base' | 'replace' | 'remove' | 'insert'
  final String op;
  final String? body;
  final String? afterStepKey;
  final int position;
  const StepRow({
    required this.id,
    required this.versionId,
    required this.stepKey,
    required this.op,
    this.body,
    this.afterStepKey,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['version_id'] = Variable<int>(versionId);
    map['step_key'] = Variable<String>(stepKey);
    map['op'] = Variable<String>(op);
    if (!nullToAbsent || body != null) {
      map['text'] = Variable<String>(body);
    }
    if (!nullToAbsent || afterStepKey != null) {
      map['after_step_key'] = Variable<String>(afterStepKey);
    }
    map['position'] = Variable<int>(position);
    return map;
  }

  VersionStepsCompanion toCompanion(bool nullToAbsent) {
    return VersionStepsCompanion(
      id: Value(id),
      versionId: Value(versionId),
      stepKey: Value(stepKey),
      op: Value(op),
      body: body == null && nullToAbsent ? const Value.absent() : Value(body),
      afterStepKey: afterStepKey == null && nullToAbsent
          ? const Value.absent()
          : Value(afterStepKey),
      position: Value(position),
    );
  }

  factory StepRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StepRow(
      id: serializer.fromJson<int>(json['id']),
      versionId: serializer.fromJson<int>(json['versionId']),
      stepKey: serializer.fromJson<String>(json['stepKey']),
      op: serializer.fromJson<String>(json['op']),
      body: serializer.fromJson<String?>(json['body']),
      afterStepKey: serializer.fromJson<String?>(json['afterStepKey']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'versionId': serializer.toJson<int>(versionId),
      'stepKey': serializer.toJson<String>(stepKey),
      'op': serializer.toJson<String>(op),
      'body': serializer.toJson<String?>(body),
      'afterStepKey': serializer.toJson<String?>(afterStepKey),
      'position': serializer.toJson<int>(position),
    };
  }

  StepRow copyWith({
    int? id,
    int? versionId,
    String? stepKey,
    String? op,
    Value<String?> body = const Value.absent(),
    Value<String?> afterStepKey = const Value.absent(),
    int? position,
  }) => StepRow(
    id: id ?? this.id,
    versionId: versionId ?? this.versionId,
    stepKey: stepKey ?? this.stepKey,
    op: op ?? this.op,
    body: body.present ? body.value : this.body,
    afterStepKey: afterStepKey.present ? afterStepKey.value : this.afterStepKey,
    position: position ?? this.position,
  );
  StepRow copyWithCompanion(VersionStepsCompanion data) {
    return StepRow(
      id: data.id.present ? data.id.value : this.id,
      versionId: data.versionId.present ? data.versionId.value : this.versionId,
      stepKey: data.stepKey.present ? data.stepKey.value : this.stepKey,
      op: data.op.present ? data.op.value : this.op,
      body: data.body.present ? data.body.value : this.body,
      afterStepKey: data.afterStepKey.present
          ? data.afterStepKey.value
          : this.afterStepKey,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StepRow(')
          ..write('id: $id, ')
          ..write('versionId: $versionId, ')
          ..write('stepKey: $stepKey, ')
          ..write('op: $op, ')
          ..write('body: $body, ')
          ..write('afterStepKey: $afterStepKey, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, versionId, stepKey, op, body, afterStepKey, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StepRow &&
          other.id == this.id &&
          other.versionId == this.versionId &&
          other.stepKey == this.stepKey &&
          other.op == this.op &&
          other.body == this.body &&
          other.afterStepKey == this.afterStepKey &&
          other.position == this.position);
}

class VersionStepsCompanion extends UpdateCompanion<StepRow> {
  final Value<int> id;
  final Value<int> versionId;
  final Value<String> stepKey;
  final Value<String> op;
  final Value<String?> body;
  final Value<String?> afterStepKey;
  final Value<int> position;
  const VersionStepsCompanion({
    this.id = const Value.absent(),
    this.versionId = const Value.absent(),
    this.stepKey = const Value.absent(),
    this.op = const Value.absent(),
    this.body = const Value.absent(),
    this.afterStepKey = const Value.absent(),
    this.position = const Value.absent(),
  });
  VersionStepsCompanion.insert({
    this.id = const Value.absent(),
    required int versionId,
    required String stepKey,
    required String op,
    this.body = const Value.absent(),
    this.afterStepKey = const Value.absent(),
    required int position,
  }) : versionId = Value(versionId),
       stepKey = Value(stepKey),
       op = Value(op),
       position = Value(position);
  static Insertable<StepRow> custom({
    Expression<int>? id,
    Expression<int>? versionId,
    Expression<String>? stepKey,
    Expression<String>? op,
    Expression<String>? body,
    Expression<String>? afterStepKey,
    Expression<int>? position,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (versionId != null) 'version_id': versionId,
      if (stepKey != null) 'step_key': stepKey,
      if (op != null) 'op': op,
      if (body != null) 'text': body,
      if (afterStepKey != null) 'after_step_key': afterStepKey,
      if (position != null) 'position': position,
    });
  }

  VersionStepsCompanion copyWith({
    Value<int>? id,
    Value<int>? versionId,
    Value<String>? stepKey,
    Value<String>? op,
    Value<String?>? body,
    Value<String?>? afterStepKey,
    Value<int>? position,
  }) {
    return VersionStepsCompanion(
      id: id ?? this.id,
      versionId: versionId ?? this.versionId,
      stepKey: stepKey ?? this.stepKey,
      op: op ?? this.op,
      body: body ?? this.body,
      afterStepKey: afterStepKey ?? this.afterStepKey,
      position: position ?? this.position,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (versionId.present) {
      map['version_id'] = Variable<int>(versionId.value);
    }
    if (stepKey.present) {
      map['step_key'] = Variable<String>(stepKey.value);
    }
    if (op.present) {
      map['op'] = Variable<String>(op.value);
    }
    if (body.present) {
      map['text'] = Variable<String>(body.value);
    }
    if (afterStepKey.present) {
      map['after_step_key'] = Variable<String>(afterStepKey.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VersionStepsCompanion(')
          ..write('id: $id, ')
          ..write('versionId: $versionId, ')
          ..write('stepKey: $stepKey, ')
          ..write('op: $op, ')
          ..write('body: $body, ')
          ..write('afterStepKey: $afterStepKey, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }
}

class $BakesTable extends Bakes with TableInfo<$BakesTable, BakeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BakesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _leafVersionIdMeta = const VerificationMeta(
    'leafVersionId',
  );
  @override
  late final GeneratedColumn<int> leafVersionId = GeneratedColumn<int>(
    'leaf_version_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES recipe_version (id)',
    ),
  );
  static const VerificationMeta _bakedAtMeta = const VerificationMeta(
    'bakedAt',
  );
  @override
  late final GeneratedColumn<int> bakedAt = GeneratedColumn<int>(
    'baked_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<int> rating = GeneratedColumn<int>(
    'rating',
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
  static const VerificationMeta _resolvedSnapshotMeta = const VerificationMeta(
    'resolvedSnapshot',
  );
  @override
  late final GeneratedColumn<String> resolvedSnapshot = GeneratedColumn<String>(
    'resolved_snapshot',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    leafVersionId,
    bakedAt,
    rating,
    notes,
    resolvedSnapshot,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bake';
  @override
  VerificationContext validateIntegrity(
    Insertable<BakeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('leaf_version_id')) {
      context.handle(
        _leafVersionIdMeta,
        leafVersionId.isAcceptableOrUnknown(
          data['leaf_version_id']!,
          _leafVersionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_leafVersionIdMeta);
    }
    if (data.containsKey('baked_at')) {
      context.handle(
        _bakedAtMeta,
        bakedAt.isAcceptableOrUnknown(data['baked_at']!, _bakedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_bakedAtMeta);
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('resolved_snapshot')) {
      context.handle(
        _resolvedSnapshotMeta,
        resolvedSnapshot.isAcceptableOrUnknown(
          data['resolved_snapshot']!,
          _resolvedSnapshotMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_resolvedSnapshotMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BakeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BakeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      leafVersionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}leaf_version_id'],
      )!,
      bakedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}baked_at'],
      )!,
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rating'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      resolvedSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resolved_snapshot'],
      )!,
    );
  }

  @override
  $BakesTable createAlias(String alias) {
    return $BakesTable(attachedDatabase, alias);
  }
}

class BakeRow extends DataClass implements Insertable<BakeRow> {
  final int id;
  final int leafVersionId;
  final int bakedAt;

  /// 1-10
  final int? rating;
  final String? notes;

  /// JSON of the resolved ingredients and steps at bake time.
  final String resolvedSnapshot;
  const BakeRow({
    required this.id,
    required this.leafVersionId,
    required this.bakedAt,
    this.rating,
    this.notes,
    required this.resolvedSnapshot,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['leaf_version_id'] = Variable<int>(leafVersionId);
    map['baked_at'] = Variable<int>(bakedAt);
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<int>(rating);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['resolved_snapshot'] = Variable<String>(resolvedSnapshot);
    return map;
  }

  BakesCompanion toCompanion(bool nullToAbsent) {
    return BakesCompanion(
      id: Value(id),
      leafVersionId: Value(leafVersionId),
      bakedAt: Value(bakedAt),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      resolvedSnapshot: Value(resolvedSnapshot),
    );
  }

  factory BakeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BakeRow(
      id: serializer.fromJson<int>(json['id']),
      leafVersionId: serializer.fromJson<int>(json['leafVersionId']),
      bakedAt: serializer.fromJson<int>(json['bakedAt']),
      rating: serializer.fromJson<int?>(json['rating']),
      notes: serializer.fromJson<String?>(json['notes']),
      resolvedSnapshot: serializer.fromJson<String>(json['resolvedSnapshot']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'leafVersionId': serializer.toJson<int>(leafVersionId),
      'bakedAt': serializer.toJson<int>(bakedAt),
      'rating': serializer.toJson<int?>(rating),
      'notes': serializer.toJson<String?>(notes),
      'resolvedSnapshot': serializer.toJson<String>(resolvedSnapshot),
    };
  }

  BakeRow copyWith({
    int? id,
    int? leafVersionId,
    int? bakedAt,
    Value<int?> rating = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    String? resolvedSnapshot,
  }) => BakeRow(
    id: id ?? this.id,
    leafVersionId: leafVersionId ?? this.leafVersionId,
    bakedAt: bakedAt ?? this.bakedAt,
    rating: rating.present ? rating.value : this.rating,
    notes: notes.present ? notes.value : this.notes,
    resolvedSnapshot: resolvedSnapshot ?? this.resolvedSnapshot,
  );
  BakeRow copyWithCompanion(BakesCompanion data) {
    return BakeRow(
      id: data.id.present ? data.id.value : this.id,
      leafVersionId: data.leafVersionId.present
          ? data.leafVersionId.value
          : this.leafVersionId,
      bakedAt: data.bakedAt.present ? data.bakedAt.value : this.bakedAt,
      rating: data.rating.present ? data.rating.value : this.rating,
      notes: data.notes.present ? data.notes.value : this.notes,
      resolvedSnapshot: data.resolvedSnapshot.present
          ? data.resolvedSnapshot.value
          : this.resolvedSnapshot,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BakeRow(')
          ..write('id: $id, ')
          ..write('leafVersionId: $leafVersionId, ')
          ..write('bakedAt: $bakedAt, ')
          ..write('rating: $rating, ')
          ..write('notes: $notes, ')
          ..write('resolvedSnapshot: $resolvedSnapshot')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, leafVersionId, bakedAt, rating, notes, resolvedSnapshot);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BakeRow &&
          other.id == this.id &&
          other.leafVersionId == this.leafVersionId &&
          other.bakedAt == this.bakedAt &&
          other.rating == this.rating &&
          other.notes == this.notes &&
          other.resolvedSnapshot == this.resolvedSnapshot);
}

class BakesCompanion extends UpdateCompanion<BakeRow> {
  final Value<int> id;
  final Value<int> leafVersionId;
  final Value<int> bakedAt;
  final Value<int?> rating;
  final Value<String?> notes;
  final Value<String> resolvedSnapshot;
  const BakesCompanion({
    this.id = const Value.absent(),
    this.leafVersionId = const Value.absent(),
    this.bakedAt = const Value.absent(),
    this.rating = const Value.absent(),
    this.notes = const Value.absent(),
    this.resolvedSnapshot = const Value.absent(),
  });
  BakesCompanion.insert({
    this.id = const Value.absent(),
    required int leafVersionId,
    required int bakedAt,
    this.rating = const Value.absent(),
    this.notes = const Value.absent(),
    required String resolvedSnapshot,
  }) : leafVersionId = Value(leafVersionId),
       bakedAt = Value(bakedAt),
       resolvedSnapshot = Value(resolvedSnapshot);
  static Insertable<BakeRow> custom({
    Expression<int>? id,
    Expression<int>? leafVersionId,
    Expression<int>? bakedAt,
    Expression<int>? rating,
    Expression<String>? notes,
    Expression<String>? resolvedSnapshot,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (leafVersionId != null) 'leaf_version_id': leafVersionId,
      if (bakedAt != null) 'baked_at': bakedAt,
      if (rating != null) 'rating': rating,
      if (notes != null) 'notes': notes,
      if (resolvedSnapshot != null) 'resolved_snapshot': resolvedSnapshot,
    });
  }

  BakesCompanion copyWith({
    Value<int>? id,
    Value<int>? leafVersionId,
    Value<int>? bakedAt,
    Value<int?>? rating,
    Value<String?>? notes,
    Value<String>? resolvedSnapshot,
  }) {
    return BakesCompanion(
      id: id ?? this.id,
      leafVersionId: leafVersionId ?? this.leafVersionId,
      bakedAt: bakedAt ?? this.bakedAt,
      rating: rating ?? this.rating,
      notes: notes ?? this.notes,
      resolvedSnapshot: resolvedSnapshot ?? this.resolvedSnapshot,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (leafVersionId.present) {
      map['leaf_version_id'] = Variable<int>(leafVersionId.value);
    }
    if (bakedAt.present) {
      map['baked_at'] = Variable<int>(bakedAt.value);
    }
    if (rating.present) {
      map['rating'] = Variable<int>(rating.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (resolvedSnapshot.present) {
      map['resolved_snapshot'] = Variable<String>(resolvedSnapshot.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BakesCompanion(')
          ..write('id: $id, ')
          ..write('leafVersionId: $leafVersionId, ')
          ..write('bakedAt: $bakedAt, ')
          ..write('rating: $rating, ')
          ..write('notes: $notes, ')
          ..write('resolvedSnapshot: $resolvedSnapshot')
          ..write(')'))
        .toString();
  }
}

class $BakeChainsTable extends BakeChains
    with TableInfo<$BakeChainsTable, BakeChainRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BakeChainsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _bakeIdMeta = const VerificationMeta('bakeId');
  @override
  late final GeneratedColumn<int> bakeId = GeneratedColumn<int>(
    'bake_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES bake (id)',
    ),
  );
  static const VerificationMeta _depthMeta = const VerificationMeta('depth');
  @override
  late final GeneratedColumn<int> depth = GeneratedColumn<int>(
    'depth',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionIdMeta = const VerificationMeta(
    'versionId',
  );
  @override
  late final GeneratedColumn<int> versionId = GeneratedColumn<int>(
    'version_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES recipe_version (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [bakeId, depth, versionId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bake_chain';
  @override
  VerificationContext validateIntegrity(
    Insertable<BakeChainRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('bake_id')) {
      context.handle(
        _bakeIdMeta,
        bakeId.isAcceptableOrUnknown(data['bake_id']!, _bakeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bakeIdMeta);
    }
    if (data.containsKey('depth')) {
      context.handle(
        _depthMeta,
        depth.isAcceptableOrUnknown(data['depth']!, _depthMeta),
      );
    } else if (isInserting) {
      context.missing(_depthMeta);
    }
    if (data.containsKey('version_id')) {
      context.handle(
        _versionIdMeta,
        versionId.isAcceptableOrUnknown(data['version_id']!, _versionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_versionIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {bakeId, depth};
  @override
  BakeChainRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BakeChainRow(
      bakeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bake_id'],
      )!,
      depth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}depth'],
      )!,
      versionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version_id'],
      )!,
    );
  }

  @override
  $BakeChainsTable createAlias(String alias) {
    return $BakeChainsTable(attachedDatabase, alias);
  }
}

class BakeChainRow extends DataClass implements Insertable<BakeChainRow> {
  final int bakeId;

  /// 0 = master
  final int depth;
  final int versionId;
  const BakeChainRow({
    required this.bakeId,
    required this.depth,
    required this.versionId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['bake_id'] = Variable<int>(bakeId);
    map['depth'] = Variable<int>(depth);
    map['version_id'] = Variable<int>(versionId);
    return map;
  }

  BakeChainsCompanion toCompanion(bool nullToAbsent) {
    return BakeChainsCompanion(
      bakeId: Value(bakeId),
      depth: Value(depth),
      versionId: Value(versionId),
    );
  }

  factory BakeChainRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BakeChainRow(
      bakeId: serializer.fromJson<int>(json['bakeId']),
      depth: serializer.fromJson<int>(json['depth']),
      versionId: serializer.fromJson<int>(json['versionId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'bakeId': serializer.toJson<int>(bakeId),
      'depth': serializer.toJson<int>(depth),
      'versionId': serializer.toJson<int>(versionId),
    };
  }

  BakeChainRow copyWith({int? bakeId, int? depth, int? versionId}) =>
      BakeChainRow(
        bakeId: bakeId ?? this.bakeId,
        depth: depth ?? this.depth,
        versionId: versionId ?? this.versionId,
      );
  BakeChainRow copyWithCompanion(BakeChainsCompanion data) {
    return BakeChainRow(
      bakeId: data.bakeId.present ? data.bakeId.value : this.bakeId,
      depth: data.depth.present ? data.depth.value : this.depth,
      versionId: data.versionId.present ? data.versionId.value : this.versionId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BakeChainRow(')
          ..write('bakeId: $bakeId, ')
          ..write('depth: $depth, ')
          ..write('versionId: $versionId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(bakeId, depth, versionId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BakeChainRow &&
          other.bakeId == this.bakeId &&
          other.depth == this.depth &&
          other.versionId == this.versionId);
}

class BakeChainsCompanion extends UpdateCompanion<BakeChainRow> {
  final Value<int> bakeId;
  final Value<int> depth;
  final Value<int> versionId;
  final Value<int> rowid;
  const BakeChainsCompanion({
    this.bakeId = const Value.absent(),
    this.depth = const Value.absent(),
    this.versionId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BakeChainsCompanion.insert({
    required int bakeId,
    required int depth,
    required int versionId,
    this.rowid = const Value.absent(),
  }) : bakeId = Value(bakeId),
       depth = Value(depth),
       versionId = Value(versionId);
  static Insertable<BakeChainRow> custom({
    Expression<int>? bakeId,
    Expression<int>? depth,
    Expression<int>? versionId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (bakeId != null) 'bake_id': bakeId,
      if (depth != null) 'depth': depth,
      if (versionId != null) 'version_id': versionId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BakeChainsCompanion copyWith({
    Value<int>? bakeId,
    Value<int>? depth,
    Value<int>? versionId,
    Value<int>? rowid,
  }) {
    return BakeChainsCompanion(
      bakeId: bakeId ?? this.bakeId,
      depth: depth ?? this.depth,
      versionId: versionId ?? this.versionId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (bakeId.present) {
      map['bake_id'] = Variable<int>(bakeId.value);
    }
    if (depth.present) {
      map['depth'] = Variable<int>(depth.value);
    }
    if (versionId.present) {
      map['version_id'] = Variable<int>(versionId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BakeChainsCompanion(')
          ..write('bakeId: $bakeId, ')
          ..write('depth: $depth, ')
          ..write('versionId: $versionId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IdeasTable extends Ideas with TableInfo<$IdeasTable, IdeaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IdeasTable(this.attachedDatabase, [this._alias]);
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
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _linkMeta = const VerificationMeta('link');
  @override
  late final GeneratedColumn<String> link = GeneratedColumn<String>(
    'link',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, notes, link, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'idea';
  @override
  VerificationContext validateIntegrity(
    Insertable<IdeaRow> instance, {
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
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('link')) {
      context.handle(
        _linkMeta,
        link.isAcceptableOrUnknown(data['link']!, _linkMeta),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IdeaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IdeaRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      link: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}link'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $IdeasTable createAlias(String alias) {
    return $IdeasTable(attachedDatabase, alias);
  }
}

class IdeaRow extends DataClass implements Insertable<IdeaRow> {
  final int id;
  final String name;

  /// Free text: where you saw it, what to change.
  final String? notes;

  /// Web address of the recipe or video. Added in schema 6.
  final String? link;
  final int createdAt;
  const IdeaRow({
    required this.id,
    required this.name,
    this.notes,
    this.link,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || link != null) {
      map['link'] = Variable<String>(link);
    }
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  IdeasCompanion toCompanion(bool nullToAbsent) {
    return IdeasCompanion(
      id: Value(id),
      name: Value(name),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      link: link == null && nullToAbsent ? const Value.absent() : Value(link),
      createdAt: Value(createdAt),
    );
  }

  factory IdeaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IdeaRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      notes: serializer.fromJson<String?>(json['notes']),
      link: serializer.fromJson<String?>(json['link']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'notes': serializer.toJson<String?>(notes),
      'link': serializer.toJson<String?>(link),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  IdeaRow copyWith({
    int? id,
    String? name,
    Value<String?> notes = const Value.absent(),
    Value<String?> link = const Value.absent(),
    int? createdAt,
  }) => IdeaRow(
    id: id ?? this.id,
    name: name ?? this.name,
    notes: notes.present ? notes.value : this.notes,
    link: link.present ? link.value : this.link,
    createdAt: createdAt ?? this.createdAt,
  );
  IdeaRow copyWithCompanion(IdeasCompanion data) {
    return IdeaRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      notes: data.notes.present ? data.notes.value : this.notes,
      link: data.link.present ? data.link.value : this.link,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IdeaRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('notes: $notes, ')
          ..write('link: $link, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, notes, link, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IdeaRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.notes == this.notes &&
          other.link == this.link &&
          other.createdAt == this.createdAt);
}

class IdeasCompanion extends UpdateCompanion<IdeaRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String?> notes;
  final Value<String?> link;
  final Value<int> createdAt;
  const IdeasCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.notes = const Value.absent(),
    this.link = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  IdeasCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.notes = const Value.absent(),
    this.link = const Value.absent(),
    required int createdAt,
  }) : name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<IdeaRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? notes,
    Expression<String>? link,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (notes != null) 'notes': notes,
      if (link != null) 'link': link,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  IdeasCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String?>? notes,
    Value<String?>? link,
    Value<int>? createdAt,
  }) {
    return IdeasCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      notes: notes ?? this.notes,
      link: link ?? this.link,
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
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (link.present) {
      map['link'] = Variable<String>(link.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IdeasCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('notes: $notes, ')
          ..write('link: $link, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $IdeaTagsTable extends IdeaTags
    with TableInfo<$IdeaTagsTable, IdeaTagRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IdeaTagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ideaIdMeta = const VerificationMeta('ideaId');
  @override
  late final GeneratedColumn<int> ideaId = GeneratedColumn<int>(
    'idea_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES idea (id)',
    ),
  );
  static const VerificationMeta _tagMeta = const VerificationMeta('tag');
  @override
  late final GeneratedColumn<String> tag = GeneratedColumn<String>(
    'tag',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [ideaId, tag];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'idea_tag';
  @override
  VerificationContext validateIntegrity(
    Insertable<IdeaTagRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('idea_id')) {
      context.handle(
        _ideaIdMeta,
        ideaId.isAcceptableOrUnknown(data['idea_id']!, _ideaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ideaIdMeta);
    }
    if (data.containsKey('tag')) {
      context.handle(
        _tagMeta,
        tag.isAcceptableOrUnknown(data['tag']!, _tagMeta),
      );
    } else if (isInserting) {
      context.missing(_tagMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ideaId, tag};
  @override
  IdeaTagRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IdeaTagRow(
      ideaId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}idea_id'],
      )!,
      tag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag'],
      )!,
    );
  }

  @override
  $IdeaTagsTable createAlias(String alias) {
    return $IdeaTagsTable(attachedDatabase, alias);
  }
}

class IdeaTagRow extends DataClass implements Insertable<IdeaTagRow> {
  final int ideaId;
  final String tag;
  const IdeaTagRow({required this.ideaId, required this.tag});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['idea_id'] = Variable<int>(ideaId);
    map['tag'] = Variable<String>(tag);
    return map;
  }

  IdeaTagsCompanion toCompanion(bool nullToAbsent) {
    return IdeaTagsCompanion(ideaId: Value(ideaId), tag: Value(tag));
  }

  factory IdeaTagRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IdeaTagRow(
      ideaId: serializer.fromJson<int>(json['ideaId']),
      tag: serializer.fromJson<String>(json['tag']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ideaId': serializer.toJson<int>(ideaId),
      'tag': serializer.toJson<String>(tag),
    };
  }

  IdeaTagRow copyWith({int? ideaId, String? tag}) =>
      IdeaTagRow(ideaId: ideaId ?? this.ideaId, tag: tag ?? this.tag);
  IdeaTagRow copyWithCompanion(IdeaTagsCompanion data) {
    return IdeaTagRow(
      ideaId: data.ideaId.present ? data.ideaId.value : this.ideaId,
      tag: data.tag.present ? data.tag.value : this.tag,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IdeaTagRow(')
          ..write('ideaId: $ideaId, ')
          ..write('tag: $tag')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(ideaId, tag);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IdeaTagRow &&
          other.ideaId == this.ideaId &&
          other.tag == this.tag);
}

class IdeaTagsCompanion extends UpdateCompanion<IdeaTagRow> {
  final Value<int> ideaId;
  final Value<String> tag;
  final Value<int> rowid;
  const IdeaTagsCompanion({
    this.ideaId = const Value.absent(),
    this.tag = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IdeaTagsCompanion.insert({
    required int ideaId,
    required String tag,
    this.rowid = const Value.absent(),
  }) : ideaId = Value(ideaId),
       tag = Value(tag);
  static Insertable<IdeaTagRow> custom({
    Expression<int>? ideaId,
    Expression<String>? tag,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ideaId != null) 'idea_id': ideaId,
      if (tag != null) 'tag': tag,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IdeaTagsCompanion copyWith({
    Value<int>? ideaId,
    Value<String>? tag,
    Value<int>? rowid,
  }) {
    return IdeaTagsCompanion(
      ideaId: ideaId ?? this.ideaId,
      tag: tag ?? this.tag,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ideaId.present) {
      map['idea_id'] = Variable<int>(ideaId.value);
    }
    if (tag.present) {
      map['tag'] = Variable<String>(tag.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IdeaTagsCompanion(')
          ..write('ideaId: $ideaId, ')
          ..write('tag: $tag, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecipeTagNamesTable extends RecipeTagNames
    with TableInfo<$RecipeTagNamesTable, RecipeTagNameRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecipeTagNamesTable(this.attachedDatabase, [this._alias]);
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
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recipe_tag_name';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecipeTagNameRow> instance, {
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecipeTagNameRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecipeTagNameRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  $RecipeTagNamesTable createAlias(String alias) {
    return $RecipeTagNamesTable(attachedDatabase, alias);
  }
}

class RecipeTagNameRow extends DataClass
    implements Insertable<RecipeTagNameRow> {
  final int id;
  final String name;
  const RecipeTagNameRow({required this.id, required this.name});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    return map;
  }

  RecipeTagNamesCompanion toCompanion(bool nullToAbsent) {
    return RecipeTagNamesCompanion(id: Value(id), name: Value(name));
  }

  factory RecipeTagNameRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecipeTagNameRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
    };
  }

  RecipeTagNameRow copyWith({int? id, String? name}) =>
      RecipeTagNameRow(id: id ?? this.id, name: name ?? this.name);
  RecipeTagNameRow copyWithCompanion(RecipeTagNamesCompanion data) {
    return RecipeTagNameRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecipeTagNameRow(')
          ..write('id: $id, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecipeTagNameRow &&
          other.id == this.id &&
          other.name == this.name);
}

class RecipeTagNamesCompanion extends UpdateCompanion<RecipeTagNameRow> {
  final Value<int> id;
  final Value<String> name;
  const RecipeTagNamesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
  });
  RecipeTagNamesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
  }) : name = Value(name);
  static Insertable<RecipeTagNameRow> custom({
    Expression<int>? id,
    Expression<String>? name,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
    });
  }

  RecipeTagNamesCompanion copyWith({Value<int>? id, Value<String>? name}) {
    return RecipeTagNamesCompanion(id: id ?? this.id, name: name ?? this.name);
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
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecipeTagNamesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }
}

class $RecipeTagsTable extends RecipeTags
    with TableInfo<$RecipeTagsTable, RecipeTagRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecipeTagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _recipeIdMeta = const VerificationMeta(
    'recipeId',
  );
  @override
  late final GeneratedColumn<int> recipeId = GeneratedColumn<int>(
    'recipe_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES recipe (id)',
    ),
  );
  static const VerificationMeta _tagIdMeta = const VerificationMeta('tagId');
  @override
  late final GeneratedColumn<int> tagId = GeneratedColumn<int>(
    'tag_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES recipe_tag_name (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [recipeId, tagId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recipe_tag';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecipeTagRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('recipe_id')) {
      context.handle(
        _recipeIdMeta,
        recipeId.isAcceptableOrUnknown(data['recipe_id']!, _recipeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_recipeIdMeta);
    }
    if (data.containsKey('tag_id')) {
      context.handle(
        _tagIdMeta,
        tagId.isAcceptableOrUnknown(data['tag_id']!, _tagIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tagIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {recipeId, tagId};
  @override
  RecipeTagRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecipeTagRow(
      recipeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recipe_id'],
      )!,
      tagId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tag_id'],
      )!,
    );
  }

  @override
  $RecipeTagsTable createAlias(String alias) {
    return $RecipeTagsTable(attachedDatabase, alias);
  }
}

class RecipeTagRow extends DataClass implements Insertable<RecipeTagRow> {
  final int recipeId;
  final int tagId;
  const RecipeTagRow({required this.recipeId, required this.tagId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['recipe_id'] = Variable<int>(recipeId);
    map['tag_id'] = Variable<int>(tagId);
    return map;
  }

  RecipeTagsCompanion toCompanion(bool nullToAbsent) {
    return RecipeTagsCompanion(recipeId: Value(recipeId), tagId: Value(tagId));
  }

  factory RecipeTagRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecipeTagRow(
      recipeId: serializer.fromJson<int>(json['recipeId']),
      tagId: serializer.fromJson<int>(json['tagId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'recipeId': serializer.toJson<int>(recipeId),
      'tagId': serializer.toJson<int>(tagId),
    };
  }

  RecipeTagRow copyWith({int? recipeId, int? tagId}) => RecipeTagRow(
    recipeId: recipeId ?? this.recipeId,
    tagId: tagId ?? this.tagId,
  );
  RecipeTagRow copyWithCompanion(RecipeTagsCompanion data) {
    return RecipeTagRow(
      recipeId: data.recipeId.present ? data.recipeId.value : this.recipeId,
      tagId: data.tagId.present ? data.tagId.value : this.tagId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecipeTagRow(')
          ..write('recipeId: $recipeId, ')
          ..write('tagId: $tagId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(recipeId, tagId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecipeTagRow &&
          other.recipeId == this.recipeId &&
          other.tagId == this.tagId);
}

class RecipeTagsCompanion extends UpdateCompanion<RecipeTagRow> {
  final Value<int> recipeId;
  final Value<int> tagId;
  final Value<int> rowid;
  const RecipeTagsCompanion({
    this.recipeId = const Value.absent(),
    this.tagId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecipeTagsCompanion.insert({
    required int recipeId,
    required int tagId,
    this.rowid = const Value.absent(),
  }) : recipeId = Value(recipeId),
       tagId = Value(tagId);
  static Insertable<RecipeTagRow> custom({
    Expression<int>? recipeId,
    Expression<int>? tagId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (recipeId != null) 'recipe_id': recipeId,
      if (tagId != null) 'tag_id': tagId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecipeTagsCompanion copyWith({
    Value<int>? recipeId,
    Value<int>? tagId,
    Value<int>? rowid,
  }) {
    return RecipeTagsCompanion(
      recipeId: recipeId ?? this.recipeId,
      tagId: tagId ?? this.tagId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (recipeId.present) {
      map['recipe_id'] = Variable<int>(recipeId.value);
    }
    if (tagId.present) {
      map['tag_id'] = Variable<int>(tagId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecipeTagsCompanion(')
          ..write('recipeId: $recipeId, ')
          ..write('tagId: $tagId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MealPlansTable extends MealPlans
    with TableInfo<$MealPlansTable, MealPlanRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MealPlansTable(this.attachedDatabase, [this._alias]);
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
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _weeksMeta = const VerificationMeta('weeks');
  @override
  late final GeneratedColumn<int> weeks = GeneratedColumn<int>(
    'weeks',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, weeks, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meal_plan';
  @override
  VerificationContext validateIntegrity(
    Insertable<MealPlanRow> instance, {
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
    if (data.containsKey('weeks')) {
      context.handle(
        _weeksMeta,
        weeks.isAcceptableOrUnknown(data['weeks']!, _weeksMeta),
      );
    } else if (isInserting) {
      context.missing(_weeksMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MealPlanRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MealPlanRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      weeks: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}weeks'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $MealPlansTable createAlias(String alias) {
    return $MealPlansTable(attachedDatabase, alias);
  }
}

class MealPlanRow extends DataClass implements Insertable<MealPlanRow> {
  final int id;
  final String name;
  final int weeks;
  final int createdAt;
  const MealPlanRow({
    required this.id,
    required this.name,
    required this.weeks,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['weeks'] = Variable<int>(weeks);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  MealPlansCompanion toCompanion(bool nullToAbsent) {
    return MealPlansCompanion(
      id: Value(id),
      name: Value(name),
      weeks: Value(weeks),
      createdAt: Value(createdAt),
    );
  }

  factory MealPlanRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MealPlanRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      weeks: serializer.fromJson<int>(json['weeks']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'weeks': serializer.toJson<int>(weeks),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  MealPlanRow copyWith({int? id, String? name, int? weeks, int? createdAt}) =>
      MealPlanRow(
        id: id ?? this.id,
        name: name ?? this.name,
        weeks: weeks ?? this.weeks,
        createdAt: createdAt ?? this.createdAt,
      );
  MealPlanRow copyWithCompanion(MealPlansCompanion data) {
    return MealPlanRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      weeks: data.weeks.present ? data.weeks.value : this.weeks,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MealPlanRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('weeks: $weeks, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, weeks, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MealPlanRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.weeks == this.weeks &&
          other.createdAt == this.createdAt);
}

class MealPlansCompanion extends UpdateCompanion<MealPlanRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<int> weeks;
  final Value<int> createdAt;
  const MealPlansCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.weeks = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  MealPlansCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required int weeks,
    required int createdAt,
  }) : name = Value(name),
       weeks = Value(weeks),
       createdAt = Value(createdAt);
  static Insertable<MealPlanRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? weeks,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (weeks != null) 'weeks': weeks,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  MealPlansCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int>? weeks,
    Value<int>? createdAt,
  }) {
    return MealPlansCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      weeks: weeks ?? this.weeks,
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
    if (weeks.present) {
      map['weeks'] = Variable<int>(weeks.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MealPlansCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('weeks: $weeks, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $PlanItemsTable extends PlanItems
    with TableInfo<$PlanItemsTable, PlanItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlanItemsTable(this.attachedDatabase, [this._alias]);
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
      'REFERENCES meal_plan (id)',
    ),
  );
  static const VerificationMeta _recipeIdMeta = const VerificationMeta(
    'recipeId',
  );
  @override
  late final GeneratedColumn<int> recipeId = GeneratedColumn<int>(
    'recipe_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES recipe (id)',
    ),
  );
  static const VerificationMeta _mealMeta = const VerificationMeta('meal');
  @override
  late final GeneratedColumn<String> meal = GeneratedColumn<String>(
    'meal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _makeDayMeta = const VerificationMeta(
    'makeDay',
  );
  @override
  late final GeneratedColumn<int> makeDay = GeneratedColumn<int>(
    'make_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _everyWeekMeta = const VerificationMeta(
    'everyWeek',
  );
  @override
  late final GeneratedColumn<bool> everyWeek = GeneratedColumn<bool>(
    'every_week',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("every_week" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _servingsMeta = const VerificationMeta(
    'servings',
  );
  @override
  late final GeneratedColumn<int> servings = GeneratedColumn<int>(
    'servings',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    planId,
    recipeId,
    meal,
    makeDay,
    everyWeek,
    servings,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'plan_item';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlanItemRow> instance, {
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
    if (data.containsKey('recipe_id')) {
      context.handle(
        _recipeIdMeta,
        recipeId.isAcceptableOrUnknown(data['recipe_id']!, _recipeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_recipeIdMeta);
    }
    if (data.containsKey('meal')) {
      context.handle(
        _mealMeta,
        meal.isAcceptableOrUnknown(data['meal']!, _mealMeta),
      );
    } else if (isInserting) {
      context.missing(_mealMeta);
    }
    if (data.containsKey('make_day')) {
      context.handle(
        _makeDayMeta,
        makeDay.isAcceptableOrUnknown(data['make_day']!, _makeDayMeta),
      );
    }
    if (data.containsKey('every_week')) {
      context.handle(
        _everyWeekMeta,
        everyWeek.isAcceptableOrUnknown(data['every_week']!, _everyWeekMeta),
      );
    }
    if (data.containsKey('servings')) {
      context.handle(
        _servingsMeta,
        servings.isAcceptableOrUnknown(data['servings']!, _servingsMeta),
      );
    } else if (isInserting) {
      context.missing(_servingsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlanItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlanItemRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      planId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}plan_id'],
      )!,
      recipeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recipe_id'],
      )!,
      meal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meal'],
      )!,
      makeDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}make_day'],
      ),
      everyWeek: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}every_week'],
      )!,
      servings: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}servings'],
      )!,
    );
  }

  @override
  $PlanItemsTable createAlias(String alias) {
    return $PlanItemsTable(attachedDatabase, alias);
  }
}

class PlanItemRow extends DataClass implements Insertable<PlanItemRow> {
  final int id;
  final int planId;
  final int recipeId;

  /// [Meal] name.
  final String meal;

  /// Plan day (0 = first Sunday) it is made; NULL = fresh each day.
  final int? makeDay;
  final bool everyWeek;
  final int servings;
  const PlanItemRow({
    required this.id,
    required this.planId,
    required this.recipeId,
    required this.meal,
    this.makeDay,
    required this.everyWeek,
    required this.servings,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['plan_id'] = Variable<int>(planId);
    map['recipe_id'] = Variable<int>(recipeId);
    map['meal'] = Variable<String>(meal);
    if (!nullToAbsent || makeDay != null) {
      map['make_day'] = Variable<int>(makeDay);
    }
    map['every_week'] = Variable<bool>(everyWeek);
    map['servings'] = Variable<int>(servings);
    return map;
  }

  PlanItemsCompanion toCompanion(bool nullToAbsent) {
    return PlanItemsCompanion(
      id: Value(id),
      planId: Value(planId),
      recipeId: Value(recipeId),
      meal: Value(meal),
      makeDay: makeDay == null && nullToAbsent
          ? const Value.absent()
          : Value(makeDay),
      everyWeek: Value(everyWeek),
      servings: Value(servings),
    );
  }

  factory PlanItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlanItemRow(
      id: serializer.fromJson<int>(json['id']),
      planId: serializer.fromJson<int>(json['planId']),
      recipeId: serializer.fromJson<int>(json['recipeId']),
      meal: serializer.fromJson<String>(json['meal']),
      makeDay: serializer.fromJson<int?>(json['makeDay']),
      everyWeek: serializer.fromJson<bool>(json['everyWeek']),
      servings: serializer.fromJson<int>(json['servings']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'planId': serializer.toJson<int>(planId),
      'recipeId': serializer.toJson<int>(recipeId),
      'meal': serializer.toJson<String>(meal),
      'makeDay': serializer.toJson<int?>(makeDay),
      'everyWeek': serializer.toJson<bool>(everyWeek),
      'servings': serializer.toJson<int>(servings),
    };
  }

  PlanItemRow copyWith({
    int? id,
    int? planId,
    int? recipeId,
    String? meal,
    Value<int?> makeDay = const Value.absent(),
    bool? everyWeek,
    int? servings,
  }) => PlanItemRow(
    id: id ?? this.id,
    planId: planId ?? this.planId,
    recipeId: recipeId ?? this.recipeId,
    meal: meal ?? this.meal,
    makeDay: makeDay.present ? makeDay.value : this.makeDay,
    everyWeek: everyWeek ?? this.everyWeek,
    servings: servings ?? this.servings,
  );
  PlanItemRow copyWithCompanion(PlanItemsCompanion data) {
    return PlanItemRow(
      id: data.id.present ? data.id.value : this.id,
      planId: data.planId.present ? data.planId.value : this.planId,
      recipeId: data.recipeId.present ? data.recipeId.value : this.recipeId,
      meal: data.meal.present ? data.meal.value : this.meal,
      makeDay: data.makeDay.present ? data.makeDay.value : this.makeDay,
      everyWeek: data.everyWeek.present ? data.everyWeek.value : this.everyWeek,
      servings: data.servings.present ? data.servings.value : this.servings,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlanItemRow(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('recipeId: $recipeId, ')
          ..write('meal: $meal, ')
          ..write('makeDay: $makeDay, ')
          ..write('everyWeek: $everyWeek, ')
          ..write('servings: $servings')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, planId, recipeId, meal, makeDay, everyWeek, servings);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlanItemRow &&
          other.id == this.id &&
          other.planId == this.planId &&
          other.recipeId == this.recipeId &&
          other.meal == this.meal &&
          other.makeDay == this.makeDay &&
          other.everyWeek == this.everyWeek &&
          other.servings == this.servings);
}

class PlanItemsCompanion extends UpdateCompanion<PlanItemRow> {
  final Value<int> id;
  final Value<int> planId;
  final Value<int> recipeId;
  final Value<String> meal;
  final Value<int?> makeDay;
  final Value<bool> everyWeek;
  final Value<int> servings;
  const PlanItemsCompanion({
    this.id = const Value.absent(),
    this.planId = const Value.absent(),
    this.recipeId = const Value.absent(),
    this.meal = const Value.absent(),
    this.makeDay = const Value.absent(),
    this.everyWeek = const Value.absent(),
    this.servings = const Value.absent(),
  });
  PlanItemsCompanion.insert({
    this.id = const Value.absent(),
    required int planId,
    required int recipeId,
    required String meal,
    this.makeDay = const Value.absent(),
    this.everyWeek = const Value.absent(),
    required int servings,
  }) : planId = Value(planId),
       recipeId = Value(recipeId),
       meal = Value(meal),
       servings = Value(servings);
  static Insertable<PlanItemRow> custom({
    Expression<int>? id,
    Expression<int>? planId,
    Expression<int>? recipeId,
    Expression<String>? meal,
    Expression<int>? makeDay,
    Expression<bool>? everyWeek,
    Expression<int>? servings,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (planId != null) 'plan_id': planId,
      if (recipeId != null) 'recipe_id': recipeId,
      if (meal != null) 'meal': meal,
      if (makeDay != null) 'make_day': makeDay,
      if (everyWeek != null) 'every_week': everyWeek,
      if (servings != null) 'servings': servings,
    });
  }

  PlanItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? planId,
    Value<int>? recipeId,
    Value<String>? meal,
    Value<int?>? makeDay,
    Value<bool>? everyWeek,
    Value<int>? servings,
  }) {
    return PlanItemsCompanion(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      recipeId: recipeId ?? this.recipeId,
      meal: meal ?? this.meal,
      makeDay: makeDay ?? this.makeDay,
      everyWeek: everyWeek ?? this.everyWeek,
      servings: servings ?? this.servings,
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
    if (recipeId.present) {
      map['recipe_id'] = Variable<int>(recipeId.value);
    }
    if (meal.present) {
      map['meal'] = Variable<String>(meal.value);
    }
    if (makeDay.present) {
      map['make_day'] = Variable<int>(makeDay.value);
    }
    if (everyWeek.present) {
      map['every_week'] = Variable<bool>(everyWeek.value);
    }
    if (servings.present) {
      map['servings'] = Variable<int>(servings.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlanItemsCompanion(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('recipeId: $recipeId, ')
          ..write('meal: $meal, ')
          ..write('makeDay: $makeDay, ')
          ..write('everyWeek: $everyWeek, ')
          ..write('servings: $servings')
          ..write(')'))
        .toString();
  }
}

class $PlanItemDaysTable extends PlanItemDays
    with TableInfo<$PlanItemDaysTable, PlanItemDayRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlanItemDaysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<int> itemId = GeneratedColumn<int>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES plan_item (id)',
    ),
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<int> day = GeneratedColumn<int>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [itemId, day];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'plan_item_day';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlanItemDayRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId, day};
  @override
  PlanItemDayRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlanItemDayRow(
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}item_id'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day'],
      )!,
    );
  }

  @override
  $PlanItemDaysTable createAlias(String alias) {
    return $PlanItemDaysTable(attachedDatabase, alias);
  }
}

class PlanItemDayRow extends DataClass implements Insertable<PlanItemDayRow> {
  final int itemId;
  final int day;
  const PlanItemDayRow({required this.itemId, required this.day});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<int>(itemId);
    map['day'] = Variable<int>(day);
    return map;
  }

  PlanItemDaysCompanion toCompanion(bool nullToAbsent) {
    return PlanItemDaysCompanion(itemId: Value(itemId), day: Value(day));
  }

  factory PlanItemDayRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlanItemDayRow(
      itemId: serializer.fromJson<int>(json['itemId']),
      day: serializer.fromJson<int>(json['day']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'itemId': serializer.toJson<int>(itemId),
      'day': serializer.toJson<int>(day),
    };
  }

  PlanItemDayRow copyWith({int? itemId, int? day}) =>
      PlanItemDayRow(itemId: itemId ?? this.itemId, day: day ?? this.day);
  PlanItemDayRow copyWithCompanion(PlanItemDaysCompanion data) {
    return PlanItemDayRow(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      day: data.day.present ? data.day.value : this.day,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlanItemDayRow(')
          ..write('itemId: $itemId, ')
          ..write('day: $day')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(itemId, day);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlanItemDayRow &&
          other.itemId == this.itemId &&
          other.day == this.day);
}

class PlanItemDaysCompanion extends UpdateCompanion<PlanItemDayRow> {
  final Value<int> itemId;
  final Value<int> day;
  final Value<int> rowid;
  const PlanItemDaysCompanion({
    this.itemId = const Value.absent(),
    this.day = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlanItemDaysCompanion.insert({
    required int itemId,
    required int day,
    this.rowid = const Value.absent(),
  }) : itemId = Value(itemId),
       day = Value(day);
  static Insertable<PlanItemDayRow> custom({
    Expression<int>? itemId,
    Expression<int>? day,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (day != null) 'day': day,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlanItemDaysCompanion copyWith({
    Value<int>? itemId,
    Value<int>? day,
    Value<int>? rowid,
  }) {
    return PlanItemDaysCompanion(
      itemId: itemId ?? this.itemId,
      day: day ?? this.day,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<int>(itemId.value);
    }
    if (day.present) {
      map['day'] = Variable<int>(day.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlanItemDaysCompanion(')
          ..write('itemId: $itemId, ')
          ..write('day: $day, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlanRunsTable extends PlanRuns
    with TableInfo<$PlanRunsTable, PlanRunRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlanRunsTable(this.attachedDatabase, [this._alias]);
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
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES meal_plan (id)',
    ),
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
  static const VerificationMeta _startDayMeta = const VerificationMeta(
    'startDay',
  );
  @override
  late final GeneratedColumn<int> startDay = GeneratedColumn<int>(
    'start_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _repeatsMeta = const VerificationMeta(
    'repeats',
  );
  @override
  late final GeneratedColumn<bool> repeats = GeneratedColumn<bool>(
    'repeats',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("repeats" IN (0, 1))',
    ),
  );
  static const VerificationMeta _plannedEndMeta = const VerificationMeta(
    'plannedEnd',
  );
  @override
  late final GeneratedColumn<int> plannedEnd = GeneratedColumn<int>(
    'planned_end',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _laidUntilMeta = const VerificationMeta(
    'laidUntil',
  );
  @override
  late final GeneratedColumn<int> laidUntil = GeneratedColumn<int>(
    'laid_until',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endDayMeta = const VerificationMeta('endDay');
  @override
  late final GeneratedColumn<int> endDay = GeneratedColumn<int>(
    'end_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    planId,
    name,
    startDay,
    repeats,
    plannedEnd,
    laidUntil,
    endDay,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'plan_run';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlanRunRow> instance, {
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
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('start_day')) {
      context.handle(
        _startDayMeta,
        startDay.isAcceptableOrUnknown(data['start_day']!, _startDayMeta),
      );
    } else if (isInserting) {
      context.missing(_startDayMeta);
    }
    if (data.containsKey('repeats')) {
      context.handle(
        _repeatsMeta,
        repeats.isAcceptableOrUnknown(data['repeats']!, _repeatsMeta),
      );
    } else if (isInserting) {
      context.missing(_repeatsMeta);
    }
    if (data.containsKey('planned_end')) {
      context.handle(
        _plannedEndMeta,
        plannedEnd.isAcceptableOrUnknown(data['planned_end']!, _plannedEndMeta),
      );
    }
    if (data.containsKey('laid_until')) {
      context.handle(
        _laidUntilMeta,
        laidUntil.isAcceptableOrUnknown(data['laid_until']!, _laidUntilMeta),
      );
    } else if (isInserting) {
      context.missing(_laidUntilMeta);
    }
    if (data.containsKey('end_day')) {
      context.handle(
        _endDayMeta,
        endDay.isAcceptableOrUnknown(data['end_day']!, _endDayMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlanRunRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlanRunRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      planId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}plan_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      startDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_day'],
      )!,
      repeats: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}repeats'],
      )!,
      plannedEnd: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}planned_end'],
      ),
      laidUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}laid_until'],
      )!,
      endDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_day'],
      ),
    );
  }

  @override
  $PlanRunsTable createAlias(String alias) {
    return $PlanRunsTable(attachedDatabase, alias);
  }
}

class PlanRunRow extends DataClass implements Insertable<PlanRunRow> {
  final int id;

  /// NULL once the saved plan is deleted; the schedule stays.
  final int? planId;
  final String name;
  final int startDay;
  final bool repeats;

  /// The last day of a plan applied once, fixed when it is laid out so later
  /// edits to the saved plan cannot move it; NULL when [repeats].
  final int? plannedEnd;

  /// The last day already copied onto the schedule.
  final int laidUntil;

  /// The last day allowed, when another plan or Stop cut the run short.
  final int? endDay;
  const PlanRunRow({
    required this.id,
    this.planId,
    required this.name,
    required this.startDay,
    required this.repeats,
    this.plannedEnd,
    required this.laidUntil,
    this.endDay,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || planId != null) {
      map['plan_id'] = Variable<int>(planId);
    }
    map['name'] = Variable<String>(name);
    map['start_day'] = Variable<int>(startDay);
    map['repeats'] = Variable<bool>(repeats);
    if (!nullToAbsent || plannedEnd != null) {
      map['planned_end'] = Variable<int>(plannedEnd);
    }
    map['laid_until'] = Variable<int>(laidUntil);
    if (!nullToAbsent || endDay != null) {
      map['end_day'] = Variable<int>(endDay);
    }
    return map;
  }

  PlanRunsCompanion toCompanion(bool nullToAbsent) {
    return PlanRunsCompanion(
      id: Value(id),
      planId: planId == null && nullToAbsent
          ? const Value.absent()
          : Value(planId),
      name: Value(name),
      startDay: Value(startDay),
      repeats: Value(repeats),
      plannedEnd: plannedEnd == null && nullToAbsent
          ? const Value.absent()
          : Value(plannedEnd),
      laidUntil: Value(laidUntil),
      endDay: endDay == null && nullToAbsent
          ? const Value.absent()
          : Value(endDay),
    );
  }

  factory PlanRunRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlanRunRow(
      id: serializer.fromJson<int>(json['id']),
      planId: serializer.fromJson<int?>(json['planId']),
      name: serializer.fromJson<String>(json['name']),
      startDay: serializer.fromJson<int>(json['startDay']),
      repeats: serializer.fromJson<bool>(json['repeats']),
      plannedEnd: serializer.fromJson<int?>(json['plannedEnd']),
      laidUntil: serializer.fromJson<int>(json['laidUntil']),
      endDay: serializer.fromJson<int?>(json['endDay']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'planId': serializer.toJson<int?>(planId),
      'name': serializer.toJson<String>(name),
      'startDay': serializer.toJson<int>(startDay),
      'repeats': serializer.toJson<bool>(repeats),
      'plannedEnd': serializer.toJson<int?>(plannedEnd),
      'laidUntil': serializer.toJson<int>(laidUntil),
      'endDay': serializer.toJson<int?>(endDay),
    };
  }

  PlanRunRow copyWith({
    int? id,
    Value<int?> planId = const Value.absent(),
    String? name,
    int? startDay,
    bool? repeats,
    Value<int?> plannedEnd = const Value.absent(),
    int? laidUntil,
    Value<int?> endDay = const Value.absent(),
  }) => PlanRunRow(
    id: id ?? this.id,
    planId: planId.present ? planId.value : this.planId,
    name: name ?? this.name,
    startDay: startDay ?? this.startDay,
    repeats: repeats ?? this.repeats,
    plannedEnd: plannedEnd.present ? plannedEnd.value : this.plannedEnd,
    laidUntil: laidUntil ?? this.laidUntil,
    endDay: endDay.present ? endDay.value : this.endDay,
  );
  PlanRunRow copyWithCompanion(PlanRunsCompanion data) {
    return PlanRunRow(
      id: data.id.present ? data.id.value : this.id,
      planId: data.planId.present ? data.planId.value : this.planId,
      name: data.name.present ? data.name.value : this.name,
      startDay: data.startDay.present ? data.startDay.value : this.startDay,
      repeats: data.repeats.present ? data.repeats.value : this.repeats,
      plannedEnd: data.plannedEnd.present
          ? data.plannedEnd.value
          : this.plannedEnd,
      laidUntil: data.laidUntil.present ? data.laidUntil.value : this.laidUntil,
      endDay: data.endDay.present ? data.endDay.value : this.endDay,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlanRunRow(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('name: $name, ')
          ..write('startDay: $startDay, ')
          ..write('repeats: $repeats, ')
          ..write('plannedEnd: $plannedEnd, ')
          ..write('laidUntil: $laidUntil, ')
          ..write('endDay: $endDay')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    planId,
    name,
    startDay,
    repeats,
    plannedEnd,
    laidUntil,
    endDay,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlanRunRow &&
          other.id == this.id &&
          other.planId == this.planId &&
          other.name == this.name &&
          other.startDay == this.startDay &&
          other.repeats == this.repeats &&
          other.plannedEnd == this.plannedEnd &&
          other.laidUntil == this.laidUntil &&
          other.endDay == this.endDay);
}

class PlanRunsCompanion extends UpdateCompanion<PlanRunRow> {
  final Value<int> id;
  final Value<int?> planId;
  final Value<String> name;
  final Value<int> startDay;
  final Value<bool> repeats;
  final Value<int?> plannedEnd;
  final Value<int> laidUntil;
  final Value<int?> endDay;
  const PlanRunsCompanion({
    this.id = const Value.absent(),
    this.planId = const Value.absent(),
    this.name = const Value.absent(),
    this.startDay = const Value.absent(),
    this.repeats = const Value.absent(),
    this.plannedEnd = const Value.absent(),
    this.laidUntil = const Value.absent(),
    this.endDay = const Value.absent(),
  });
  PlanRunsCompanion.insert({
    this.id = const Value.absent(),
    this.planId = const Value.absent(),
    required String name,
    required int startDay,
    required bool repeats,
    this.plannedEnd = const Value.absent(),
    required int laidUntil,
    this.endDay = const Value.absent(),
  }) : name = Value(name),
       startDay = Value(startDay),
       repeats = Value(repeats),
       laidUntil = Value(laidUntil);
  static Insertable<PlanRunRow> custom({
    Expression<int>? id,
    Expression<int>? planId,
    Expression<String>? name,
    Expression<int>? startDay,
    Expression<bool>? repeats,
    Expression<int>? plannedEnd,
    Expression<int>? laidUntil,
    Expression<int>? endDay,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (planId != null) 'plan_id': planId,
      if (name != null) 'name': name,
      if (startDay != null) 'start_day': startDay,
      if (repeats != null) 'repeats': repeats,
      if (plannedEnd != null) 'planned_end': plannedEnd,
      if (laidUntil != null) 'laid_until': laidUntil,
      if (endDay != null) 'end_day': endDay,
    });
  }

  PlanRunsCompanion copyWith({
    Value<int>? id,
    Value<int?>? planId,
    Value<String>? name,
    Value<int>? startDay,
    Value<bool>? repeats,
    Value<int?>? plannedEnd,
    Value<int>? laidUntil,
    Value<int?>? endDay,
  }) {
    return PlanRunsCompanion(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      name: name ?? this.name,
      startDay: startDay ?? this.startDay,
      repeats: repeats ?? this.repeats,
      plannedEnd: plannedEnd ?? this.plannedEnd,
      laidUntil: laidUntil ?? this.laidUntil,
      endDay: endDay ?? this.endDay,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (startDay.present) {
      map['start_day'] = Variable<int>(startDay.value);
    }
    if (repeats.present) {
      map['repeats'] = Variable<bool>(repeats.value);
    }
    if (plannedEnd.present) {
      map['planned_end'] = Variable<int>(plannedEnd.value);
    }
    if (laidUntil.present) {
      map['laid_until'] = Variable<int>(laidUntil.value);
    }
    if (endDay.present) {
      map['end_day'] = Variable<int>(endDay.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlanRunsCompanion(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('name: $name, ')
          ..write('startDay: $startDay, ')
          ..write('repeats: $repeats, ')
          ..write('plannedEnd: $plannedEnd, ')
          ..write('laidUntil: $laidUntil, ')
          ..write('endDay: $endDay')
          ..write(')'))
        .toString();
  }
}

class $ScheduleMakesTable extends ScheduleMakes
    with TableInfo<$ScheduleMakesTable, ScheduleMakeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScheduleMakesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _runIdMeta = const VerificationMeta('runId');
  @override
  late final GeneratedColumn<int> runId = GeneratedColumn<int>(
    'run_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES plan_run (id)',
    ),
  );
  static const VerificationMeta _recipeIdMeta = const VerificationMeta(
    'recipeId',
  );
  @override
  late final GeneratedColumn<int> recipeId = GeneratedColumn<int>(
    'recipe_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES recipe (id)',
    ),
  );
  static const VerificationMeta _mealMeta = const VerificationMeta('meal');
  @override
  late final GeneratedColumn<String> meal = GeneratedColumn<String>(
    'meal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<int> day = GeneratedColumn<int>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _servingsMeta = const VerificationMeta(
    'servings',
  );
  @override
  late final GeneratedColumn<int> servings = GeneratedColumn<int>(
    'servings',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    runId,
    recipeId,
    meal,
    day,
    servings,
    done,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'schedule_make';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduleMakeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('run_id')) {
      context.handle(
        _runIdMeta,
        runId.isAcceptableOrUnknown(data['run_id']!, _runIdMeta),
      );
    }
    if (data.containsKey('recipe_id')) {
      context.handle(
        _recipeIdMeta,
        recipeId.isAcceptableOrUnknown(data['recipe_id']!, _recipeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_recipeIdMeta);
    }
    if (data.containsKey('meal')) {
      context.handle(
        _mealMeta,
        meal.isAcceptableOrUnknown(data['meal']!, _mealMeta),
      );
    } else if (isInserting) {
      context.missing(_mealMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('servings')) {
      context.handle(
        _servingsMeta,
        servings.isAcceptableOrUnknown(data['servings']!, _servingsMeta),
      );
    } else if (isInserting) {
      context.missing(_servingsMeta);
    }
    if (data.containsKey('done')) {
      context.handle(
        _doneMeta,
        done.isAcceptableOrUnknown(data['done']!, _doneMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScheduleMakeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduleMakeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      runId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}run_id'],
      ),
      recipeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recipe_id'],
      )!,
      meal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meal'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day'],
      )!,
      servings: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}servings'],
      )!,
      done: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}done'],
      )!,
    );
  }

  @override
  $ScheduleMakesTable createAlias(String alias) {
    return $ScheduleMakesTable(attachedDatabase, alias);
  }
}

class ScheduleMakeRow extends DataClass implements Insertable<ScheduleMakeRow> {
  final int id;

  /// NULL = added to the calendar by hand, not from a plan.
  final int? runId;
  final int recipeId;

  /// [Meal] name.
  final String meal;
  final int day;
  final int servings;
  final bool done;
  const ScheduleMakeRow({
    required this.id,
    this.runId,
    required this.recipeId,
    required this.meal,
    required this.day,
    required this.servings,
    required this.done,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || runId != null) {
      map['run_id'] = Variable<int>(runId);
    }
    map['recipe_id'] = Variable<int>(recipeId);
    map['meal'] = Variable<String>(meal);
    map['day'] = Variable<int>(day);
    map['servings'] = Variable<int>(servings);
    map['done'] = Variable<bool>(done);
    return map;
  }

  ScheduleMakesCompanion toCompanion(bool nullToAbsent) {
    return ScheduleMakesCompanion(
      id: Value(id),
      runId: runId == null && nullToAbsent
          ? const Value.absent()
          : Value(runId),
      recipeId: Value(recipeId),
      meal: Value(meal),
      day: Value(day),
      servings: Value(servings),
      done: Value(done),
    );
  }

  factory ScheduleMakeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduleMakeRow(
      id: serializer.fromJson<int>(json['id']),
      runId: serializer.fromJson<int?>(json['runId']),
      recipeId: serializer.fromJson<int>(json['recipeId']),
      meal: serializer.fromJson<String>(json['meal']),
      day: serializer.fromJson<int>(json['day']),
      servings: serializer.fromJson<int>(json['servings']),
      done: serializer.fromJson<bool>(json['done']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'runId': serializer.toJson<int?>(runId),
      'recipeId': serializer.toJson<int>(recipeId),
      'meal': serializer.toJson<String>(meal),
      'day': serializer.toJson<int>(day),
      'servings': serializer.toJson<int>(servings),
      'done': serializer.toJson<bool>(done),
    };
  }

  ScheduleMakeRow copyWith({
    int? id,
    Value<int?> runId = const Value.absent(),
    int? recipeId,
    String? meal,
    int? day,
    int? servings,
    bool? done,
  }) => ScheduleMakeRow(
    id: id ?? this.id,
    runId: runId.present ? runId.value : this.runId,
    recipeId: recipeId ?? this.recipeId,
    meal: meal ?? this.meal,
    day: day ?? this.day,
    servings: servings ?? this.servings,
    done: done ?? this.done,
  );
  ScheduleMakeRow copyWithCompanion(ScheduleMakesCompanion data) {
    return ScheduleMakeRow(
      id: data.id.present ? data.id.value : this.id,
      runId: data.runId.present ? data.runId.value : this.runId,
      recipeId: data.recipeId.present ? data.recipeId.value : this.recipeId,
      meal: data.meal.present ? data.meal.value : this.meal,
      day: data.day.present ? data.day.value : this.day,
      servings: data.servings.present ? data.servings.value : this.servings,
      done: data.done.present ? data.done.value : this.done,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleMakeRow(')
          ..write('id: $id, ')
          ..write('runId: $runId, ')
          ..write('recipeId: $recipeId, ')
          ..write('meal: $meal, ')
          ..write('day: $day, ')
          ..write('servings: $servings, ')
          ..write('done: $done')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, runId, recipeId, meal, day, servings, done);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduleMakeRow &&
          other.id == this.id &&
          other.runId == this.runId &&
          other.recipeId == this.recipeId &&
          other.meal == this.meal &&
          other.day == this.day &&
          other.servings == this.servings &&
          other.done == this.done);
}

class ScheduleMakesCompanion extends UpdateCompanion<ScheduleMakeRow> {
  final Value<int> id;
  final Value<int?> runId;
  final Value<int> recipeId;
  final Value<String> meal;
  final Value<int> day;
  final Value<int> servings;
  final Value<bool> done;
  const ScheduleMakesCompanion({
    this.id = const Value.absent(),
    this.runId = const Value.absent(),
    this.recipeId = const Value.absent(),
    this.meal = const Value.absent(),
    this.day = const Value.absent(),
    this.servings = const Value.absent(),
    this.done = const Value.absent(),
  });
  ScheduleMakesCompanion.insert({
    this.id = const Value.absent(),
    this.runId = const Value.absent(),
    required int recipeId,
    required String meal,
    required int day,
    required int servings,
    this.done = const Value.absent(),
  }) : recipeId = Value(recipeId),
       meal = Value(meal),
       day = Value(day),
       servings = Value(servings);
  static Insertable<ScheduleMakeRow> custom({
    Expression<int>? id,
    Expression<int>? runId,
    Expression<int>? recipeId,
    Expression<String>? meal,
    Expression<int>? day,
    Expression<int>? servings,
    Expression<bool>? done,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (runId != null) 'run_id': runId,
      if (recipeId != null) 'recipe_id': recipeId,
      if (meal != null) 'meal': meal,
      if (day != null) 'day': day,
      if (servings != null) 'servings': servings,
      if (done != null) 'done': done,
    });
  }

  ScheduleMakesCompanion copyWith({
    Value<int>? id,
    Value<int?>? runId,
    Value<int>? recipeId,
    Value<String>? meal,
    Value<int>? day,
    Value<int>? servings,
    Value<bool>? done,
  }) {
    return ScheduleMakesCompanion(
      id: id ?? this.id,
      runId: runId ?? this.runId,
      recipeId: recipeId ?? this.recipeId,
      meal: meal ?? this.meal,
      day: day ?? this.day,
      servings: servings ?? this.servings,
      done: done ?? this.done,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (runId.present) {
      map['run_id'] = Variable<int>(runId.value);
    }
    if (recipeId.present) {
      map['recipe_id'] = Variable<int>(recipeId.value);
    }
    if (meal.present) {
      map['meal'] = Variable<String>(meal.value);
    }
    if (day.present) {
      map['day'] = Variable<int>(day.value);
    }
    if (servings.present) {
      map['servings'] = Variable<int>(servings.value);
    }
    if (done.present) {
      map['done'] = Variable<bool>(done.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleMakesCompanion(')
          ..write('id: $id, ')
          ..write('runId: $runId, ')
          ..write('recipeId: $recipeId, ')
          ..write('meal: $meal, ')
          ..write('day: $day, ')
          ..write('servings: $servings, ')
          ..write('done: $done')
          ..write(')'))
        .toString();
  }
}

class $ScheduleEatsTable extends ScheduleEats
    with TableInfo<$ScheduleEatsTable, ScheduleEatRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScheduleEatsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _makeIdMeta = const VerificationMeta('makeId');
  @override
  late final GeneratedColumn<int> makeId = GeneratedColumn<int>(
    'make_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES schedule_make (id)',
    ),
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<int> day = GeneratedColumn<int>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, makeId, day];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'schedule_eat';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduleEatRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('make_id')) {
      context.handle(
        _makeIdMeta,
        makeId.isAcceptableOrUnknown(data['make_id']!, _makeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_makeIdMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScheduleEatRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduleEatRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      makeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}make_id'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day'],
      )!,
    );
  }

  @override
  $ScheduleEatsTable createAlias(String alias) {
    return $ScheduleEatsTable(attachedDatabase, alias);
  }
}

class ScheduleEatRow extends DataClass implements Insertable<ScheduleEatRow> {
  final int id;
  final int makeId;
  final int day;
  const ScheduleEatRow({
    required this.id,
    required this.makeId,
    required this.day,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['make_id'] = Variable<int>(makeId);
    map['day'] = Variable<int>(day);
    return map;
  }

  ScheduleEatsCompanion toCompanion(bool nullToAbsent) {
    return ScheduleEatsCompanion(
      id: Value(id),
      makeId: Value(makeId),
      day: Value(day),
    );
  }

  factory ScheduleEatRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduleEatRow(
      id: serializer.fromJson<int>(json['id']),
      makeId: serializer.fromJson<int>(json['makeId']),
      day: serializer.fromJson<int>(json['day']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'makeId': serializer.toJson<int>(makeId),
      'day': serializer.toJson<int>(day),
    };
  }

  ScheduleEatRow copyWith({int? id, int? makeId, int? day}) => ScheduleEatRow(
    id: id ?? this.id,
    makeId: makeId ?? this.makeId,
    day: day ?? this.day,
  );
  ScheduleEatRow copyWithCompanion(ScheduleEatsCompanion data) {
    return ScheduleEatRow(
      id: data.id.present ? data.id.value : this.id,
      makeId: data.makeId.present ? data.makeId.value : this.makeId,
      day: data.day.present ? data.day.value : this.day,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleEatRow(')
          ..write('id: $id, ')
          ..write('makeId: $makeId, ')
          ..write('day: $day')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, makeId, day);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduleEatRow &&
          other.id == this.id &&
          other.makeId == this.makeId &&
          other.day == this.day);
}

class ScheduleEatsCompanion extends UpdateCompanion<ScheduleEatRow> {
  final Value<int> id;
  final Value<int> makeId;
  final Value<int> day;
  const ScheduleEatsCompanion({
    this.id = const Value.absent(),
    this.makeId = const Value.absent(),
    this.day = const Value.absent(),
  });
  ScheduleEatsCompanion.insert({
    this.id = const Value.absent(),
    required int makeId,
    required int day,
  }) : makeId = Value(makeId),
       day = Value(day);
  static Insertable<ScheduleEatRow> custom({
    Expression<int>? id,
    Expression<int>? makeId,
    Expression<int>? day,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (makeId != null) 'make_id': makeId,
      if (day != null) 'day': day,
    });
  }

  ScheduleEatsCompanion copyWith({
    Value<int>? id,
    Value<int>? makeId,
    Value<int>? day,
  }) {
    return ScheduleEatsCompanion(
      id: id ?? this.id,
      makeId: makeId ?? this.makeId,
      day: day ?? this.day,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (makeId.present) {
      map['make_id'] = Variable<int>(makeId.value);
    }
    if (day.present) {
      map['day'] = Variable<int>(day.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleEatsCompanion(')
          ..write('id: $id, ')
          ..write('makeId: $makeId, ')
          ..write('day: $day')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  late final $IngredientsTable ingredients = $IngredientsTable(this);
  late final $RecipeVersionsTable recipeVersions = $RecipeVersionsTable(this);
  late final $BranchesTable branches = $BranchesTable(this);
  late final $RecipesTable recipes = $RecipesTable(this);
  late final $VersionLinesTable versionLines = $VersionLinesTable(this);
  late final $VersionStepsTable versionSteps = $VersionStepsTable(this);
  late final $BakesTable bakes = $BakesTable(this);
  late final $BakeChainsTable bakeChains = $BakeChainsTable(this);
  late final $IdeasTable ideas = $IdeasTable(this);
  late final $IdeaTagsTable ideaTags = $IdeaTagsTable(this);
  late final $RecipeTagNamesTable recipeTagNames = $RecipeTagNamesTable(this);
  late final $RecipeTagsTable recipeTags = $RecipeTagsTable(this);
  late final $MealPlansTable mealPlans = $MealPlansTable(this);
  late final $PlanItemsTable planItems = $PlanItemsTable(this);
  late final $PlanItemDaysTable planItemDays = $PlanItemDaysTable(this);
  late final $PlanRunsTable planRuns = $PlanRunsTable(this);
  late final $ScheduleMakesTable scheduleMakes = $ScheduleMakesTable(this);
  late final $ScheduleEatsTable scheduleEats = $ScheduleEatsTable(this);
  late final Index idxRecipeParent = Index(
    'idx_recipe_parent',
    'CREATE INDEX idx_recipe_parent ON recipe (parent_recipe_id)',
  );
  late final Index idxVersionRecipeBranch = Index(
    'idx_version_recipe_branch',
    'CREATE INDEX idx_version_recipe_branch ON recipe_version (recipe_id, branch_id)',
  );
  late final Index idxLineVersion = Index(
    'idx_line_version',
    'CREATE INDEX idx_line_version ON version_line (version_id)',
  );
  late final Index idxStepVersion = Index(
    'idx_step_version',
    'CREATE INDEX idx_step_version ON version_step (version_id)',
  );
  late final Index idxBakeLeaf = Index(
    'idx_bake_leaf',
    'CREATE INDEX idx_bake_leaf ON bake (leaf_version_id)',
  );
  late final Index idxBakeChainVersion = Index(
    'idx_bake_chain_version',
    'CREATE INDEX idx_bake_chain_version ON bake_chain (version_id)',
  );
  late final Index idxScheduleMakeRun = Index(
    'idx_schedule_make_run',
    'CREATE INDEX idx_schedule_make_run ON schedule_make (run_id)',
  );
  late final Index idxScheduleEatMake = Index(
    'idx_schedule_eat_make',
    'CREATE INDEX idx_schedule_eat_make ON schedule_eat (make_id)',
  );
  late final RecipeDao recipeDao = RecipeDao(this as AppDatabase);
  late final VersionDao versionDao = VersionDao(this as AppDatabase);
  late final BakeDao bakeDao = BakeDao(this as AppDatabase);
  late final IdeaDao ideaDao = IdeaDao(this as AppDatabase);
  late final TagDao tagDao = TagDao(this as AppDatabase);
  late final PlanDao planDao = PlanDao(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    ingredients,
    recipeVersions,
    branches,
    recipes,
    versionLines,
    versionSteps,
    bakes,
    bakeChains,
    ideas,
    ideaTags,
    recipeTagNames,
    recipeTags,
    mealPlans,
    planItems,
    planItemDays,
    planRuns,
    scheduleMakes,
    scheduleEats,
    idxRecipeParent,
    idxVersionRecipeBranch,
    idxLineVersion,
    idxStepVersion,
    idxBakeLeaf,
    idxBakeChainVersion,
    idxScheduleMakeRun,
    idxScheduleEatMake,
  ];
}
