// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $BatchesTable extends Batches with TableInfo<$BatchesTable, BatchRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BatchesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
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
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'batches';
  @override
  VerificationContext validateIntegrity(Insertable<BatchRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BatchRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BatchRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $BatchesTable createAlias(String alias) {
    return $BatchesTable(attachedDatabase, alias);
  }
}

class BatchRow extends DataClass implements Insertable<BatchRow> {
  final int id;
  final String name;
  final DateTime createdAt;
  const BatchRow({required this.id, required this.name, required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  BatchesCompanion toCompanion(bool nullToAbsent) {
    return BatchesCompanion(id: Value(id), name: Value(name), createdAt: Value(createdAt));
  }

  factory BatchRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BatchRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  BatchRow copyWith({int? id, String? name, DateTime? createdAt}) =>
      BatchRow(id: id ?? this.id, name: name ?? this.name, createdAt: createdAt ?? this.createdAt);
  BatchRow copyWithCompanion(BatchesCompanion data) {
    return BatchRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BatchRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BatchRow && other.id == this.id && other.name == this.name && other.createdAt == this.createdAt);
}

class BatchesCompanion extends UpdateCompanion<BatchRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<DateTime> createdAt;
  const BatchesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  BatchesCompanion.insert({this.id = const Value.absent(), required String name, required DateTime createdAt})
    : name = Value(name),
      createdAt = Value(createdAt);
  static Insertable<BatchRow> custom({Expression<int>? id, Expression<String>? name, Expression<DateTime>? createdAt}) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  BatchesCompanion copyWith({Value<int>? id, Value<String>? name, Value<DateTime>? createdAt}) {
    return BatchesCompanion(id: id ?? this.id, name: name ?? this.name, createdAt: createdAt ?? this.createdAt);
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
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BatchesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $ChecksTable extends Checks with TableInfo<$ChecksTable, CheckRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChecksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _imeiMeta = const VerificationMeta('imei');
  @override
  late final GeneratedColumn<String> imei = GeneratedColumn<String>(
    'imei',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(minTextLength: 15, maxTextLength: 15),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _batchIdMeta = const VerificationMeta('batchId');
  @override
  late final GeneratedColumn<int> batchId = GeneratedColumn<int>(
    'batch_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES batches (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _dutyStatusMeta = const VerificationMeta('dutyStatus');
  @override
  late final GeneratedColumn<String> dutyStatus = GeneratedColumn<String>(
    'duty_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalPkrMeta = const VerificationMeta('totalPkr');
  @override
  late final GeneratedColumn<double> totalPkr = GeneratedColumn<double>(
    'total_pkr',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalTextMeta = const VerificationMeta('totalText');
  @override
  late final GeneratedColumn<String> totalText = GeneratedColumn<String>(
    'total_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deviceJsonMeta = const VerificationMeta('deviceJson');
  @override
  late final GeneratedColumn<String> deviceJson = GeneratedColumn<String>(
    'device_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ptaStatusMeta = const VerificationMeta('ptaStatus');
  @override
  late final GeneratedColumn<String> ptaStatus = GeneratedColumn<String>(
    'pta_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ptaMessageMeta = const VerificationMeta('ptaMessage');
  @override
  late final GeneratedColumn<String> ptaMessage = GeneratedColumn<String>(
    'pta_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ptaCheckedAtMeta = const VerificationMeta('ptaCheckedAt');
  @override
  late final GeneratedColumn<DateTime> ptaCheckedAt = GeneratedColumn<DateTime>(
    'pta_checked_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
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
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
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
    imei,
    batchId,
    dutyStatus,
    totalPkr,
    totalText,
    deviceJson,
    ptaStatus,
    ptaMessage,
    ptaCheckedAt,
    note,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'checks';
  @override
  VerificationContext validateIntegrity(Insertable<CheckRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('imei')) {
      context.handle(_imeiMeta, imei.isAcceptableOrUnknown(data['imei']!, _imeiMeta));
    } else if (isInserting) {
      context.missing(_imeiMeta);
    }
    if (data.containsKey('batch_id')) {
      context.handle(_batchIdMeta, batchId.isAcceptableOrUnknown(data['batch_id']!, _batchIdMeta));
    }
    if (data.containsKey('duty_status')) {
      context.handle(_dutyStatusMeta, dutyStatus.isAcceptableOrUnknown(data['duty_status']!, _dutyStatusMeta));
    } else if (isInserting) {
      context.missing(_dutyStatusMeta);
    }
    if (data.containsKey('total_pkr')) {
      context.handle(_totalPkrMeta, totalPkr.isAcceptableOrUnknown(data['total_pkr']!, _totalPkrMeta));
    }
    if (data.containsKey('total_text')) {
      context.handle(_totalTextMeta, totalText.isAcceptableOrUnknown(data['total_text']!, _totalTextMeta));
    }
    if (data.containsKey('device_json')) {
      context.handle(_deviceJsonMeta, deviceJson.isAcceptableOrUnknown(data['device_json']!, _deviceJsonMeta));
    }
    if (data.containsKey('pta_status')) {
      context.handle(_ptaStatusMeta, ptaStatus.isAcceptableOrUnknown(data['pta_status']!, _ptaStatusMeta));
    }
    if (data.containsKey('pta_message')) {
      context.handle(_ptaMessageMeta, ptaMessage.isAcceptableOrUnknown(data['pta_message']!, _ptaMessageMeta));
    }
    if (data.containsKey('pta_checked_at')) {
      context.handle(_ptaCheckedAtMeta, ptaCheckedAt.isAcceptableOrUnknown(data['pta_checked_at']!, _ptaCheckedAtMeta));
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CheckRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CheckRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      imei: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}imei'])!,
      batchId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}batch_id']),
      dutyStatus: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}duty_status'])!,
      totalPkr: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}total_pkr']),
      totalText: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}total_text']),
      deviceJson: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}device_json']),
      ptaStatus: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}pta_status']),
      ptaMessage: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}pta_message']),
      ptaCheckedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}pta_checked_at']),
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note']),
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $ChecksTable createAlias(String alias) {
    return $ChecksTable(attachedDatabase, alias);
  }
}

class CheckRow extends DataClass implements Insertable<CheckRow> {
  final int id;
  final String imei;
  final int? batchId;
  final String dutyStatus;
  final double? totalPkr;
  final String? totalText;
  final String? deviceJson;
  final String? ptaStatus;
  final String? ptaMessage;
  final DateTime? ptaCheckedAt;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;
  const CheckRow({
    required this.id,
    required this.imei,
    this.batchId,
    required this.dutyStatus,
    this.totalPkr,
    this.totalText,
    this.deviceJson,
    this.ptaStatus,
    this.ptaMessage,
    this.ptaCheckedAt,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['imei'] = Variable<String>(imei);
    if (!nullToAbsent || batchId != null) {
      map['batch_id'] = Variable<int>(batchId);
    }
    map['duty_status'] = Variable<String>(dutyStatus);
    if (!nullToAbsent || totalPkr != null) {
      map['total_pkr'] = Variable<double>(totalPkr);
    }
    if (!nullToAbsent || totalText != null) {
      map['total_text'] = Variable<String>(totalText);
    }
    if (!nullToAbsent || deviceJson != null) {
      map['device_json'] = Variable<String>(deviceJson);
    }
    if (!nullToAbsent || ptaStatus != null) {
      map['pta_status'] = Variable<String>(ptaStatus);
    }
    if (!nullToAbsent || ptaMessage != null) {
      map['pta_message'] = Variable<String>(ptaMessage);
    }
    if (!nullToAbsent || ptaCheckedAt != null) {
      map['pta_checked_at'] = Variable<DateTime>(ptaCheckedAt);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ChecksCompanion toCompanion(bool nullToAbsent) {
    return ChecksCompanion(
      id: Value(id),
      imei: Value(imei),
      batchId: batchId == null && nullToAbsent ? const Value.absent() : Value(batchId),
      dutyStatus: Value(dutyStatus),
      totalPkr: totalPkr == null && nullToAbsent ? const Value.absent() : Value(totalPkr),
      totalText: totalText == null && nullToAbsent ? const Value.absent() : Value(totalText),
      deviceJson: deviceJson == null && nullToAbsent ? const Value.absent() : Value(deviceJson),
      ptaStatus: ptaStatus == null && nullToAbsent ? const Value.absent() : Value(ptaStatus),
      ptaMessage: ptaMessage == null && nullToAbsent ? const Value.absent() : Value(ptaMessage),
      ptaCheckedAt: ptaCheckedAt == null && nullToAbsent ? const Value.absent() : Value(ptaCheckedAt),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CheckRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CheckRow(
      id: serializer.fromJson<int>(json['id']),
      imei: serializer.fromJson<String>(json['imei']),
      batchId: serializer.fromJson<int?>(json['batchId']),
      dutyStatus: serializer.fromJson<String>(json['dutyStatus']),
      totalPkr: serializer.fromJson<double?>(json['totalPkr']),
      totalText: serializer.fromJson<String?>(json['totalText']),
      deviceJson: serializer.fromJson<String?>(json['deviceJson']),
      ptaStatus: serializer.fromJson<String?>(json['ptaStatus']),
      ptaMessage: serializer.fromJson<String?>(json['ptaMessage']),
      ptaCheckedAt: serializer.fromJson<DateTime?>(json['ptaCheckedAt']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'imei': serializer.toJson<String>(imei),
      'batchId': serializer.toJson<int?>(batchId),
      'dutyStatus': serializer.toJson<String>(dutyStatus),
      'totalPkr': serializer.toJson<double?>(totalPkr),
      'totalText': serializer.toJson<String?>(totalText),
      'deviceJson': serializer.toJson<String?>(deviceJson),
      'ptaStatus': serializer.toJson<String?>(ptaStatus),
      'ptaMessage': serializer.toJson<String?>(ptaMessage),
      'ptaCheckedAt': serializer.toJson<DateTime?>(ptaCheckedAt),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CheckRow copyWith({
    int? id,
    String? imei,
    Value<int?> batchId = const Value.absent(),
    String? dutyStatus,
    Value<double?> totalPkr = const Value.absent(),
    Value<String?> totalText = const Value.absent(),
    Value<String?> deviceJson = const Value.absent(),
    Value<String?> ptaStatus = const Value.absent(),
    Value<String?> ptaMessage = const Value.absent(),
    Value<DateTime?> ptaCheckedAt = const Value.absent(),
    Value<String?> note = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => CheckRow(
    id: id ?? this.id,
    imei: imei ?? this.imei,
    batchId: batchId.present ? batchId.value : this.batchId,
    dutyStatus: dutyStatus ?? this.dutyStatus,
    totalPkr: totalPkr.present ? totalPkr.value : this.totalPkr,
    totalText: totalText.present ? totalText.value : this.totalText,
    deviceJson: deviceJson.present ? deviceJson.value : this.deviceJson,
    ptaStatus: ptaStatus.present ? ptaStatus.value : this.ptaStatus,
    ptaMessage: ptaMessage.present ? ptaMessage.value : this.ptaMessage,
    ptaCheckedAt: ptaCheckedAt.present ? ptaCheckedAt.value : this.ptaCheckedAt,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CheckRow copyWithCompanion(ChecksCompanion data) {
    return CheckRow(
      id: data.id.present ? data.id.value : this.id,
      imei: data.imei.present ? data.imei.value : this.imei,
      batchId: data.batchId.present ? data.batchId.value : this.batchId,
      dutyStatus: data.dutyStatus.present ? data.dutyStatus.value : this.dutyStatus,
      totalPkr: data.totalPkr.present ? data.totalPkr.value : this.totalPkr,
      totalText: data.totalText.present ? data.totalText.value : this.totalText,
      deviceJson: data.deviceJson.present ? data.deviceJson.value : this.deviceJson,
      ptaStatus: data.ptaStatus.present ? data.ptaStatus.value : this.ptaStatus,
      ptaMessage: data.ptaMessage.present ? data.ptaMessage.value : this.ptaMessage,
      ptaCheckedAt: data.ptaCheckedAt.present ? data.ptaCheckedAt.value : this.ptaCheckedAt,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CheckRow(')
          ..write('id: $id, ')
          ..write('imei: $imei, ')
          ..write('batchId: $batchId, ')
          ..write('dutyStatus: $dutyStatus, ')
          ..write('totalPkr: $totalPkr, ')
          ..write('totalText: $totalText, ')
          ..write('deviceJson: $deviceJson, ')
          ..write('ptaStatus: $ptaStatus, ')
          ..write('ptaMessage: $ptaMessage, ')
          ..write('ptaCheckedAt: $ptaCheckedAt, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    imei,
    batchId,
    dutyStatus,
    totalPkr,
    totalText,
    deviceJson,
    ptaStatus,
    ptaMessage,
    ptaCheckedAt,
    note,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CheckRow &&
          other.id == this.id &&
          other.imei == this.imei &&
          other.batchId == this.batchId &&
          other.dutyStatus == this.dutyStatus &&
          other.totalPkr == this.totalPkr &&
          other.totalText == this.totalText &&
          other.deviceJson == this.deviceJson &&
          other.ptaStatus == this.ptaStatus &&
          other.ptaMessage == this.ptaMessage &&
          other.ptaCheckedAt == this.ptaCheckedAt &&
          other.note == this.note &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ChecksCompanion extends UpdateCompanion<CheckRow> {
  final Value<int> id;
  final Value<String> imei;
  final Value<int?> batchId;
  final Value<String> dutyStatus;
  final Value<double?> totalPkr;
  final Value<String?> totalText;
  final Value<String?> deviceJson;
  final Value<String?> ptaStatus;
  final Value<String?> ptaMessage;
  final Value<DateTime?> ptaCheckedAt;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const ChecksCompanion({
    this.id = const Value.absent(),
    this.imei = const Value.absent(),
    this.batchId = const Value.absent(),
    this.dutyStatus = const Value.absent(),
    this.totalPkr = const Value.absent(),
    this.totalText = const Value.absent(),
    this.deviceJson = const Value.absent(),
    this.ptaStatus = const Value.absent(),
    this.ptaMessage = const Value.absent(),
    this.ptaCheckedAt = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ChecksCompanion.insert({
    this.id = const Value.absent(),
    required String imei,
    this.batchId = const Value.absent(),
    required String dutyStatus,
    this.totalPkr = const Value.absent(),
    this.totalText = const Value.absent(),
    this.deviceJson = const Value.absent(),
    this.ptaStatus = const Value.absent(),
    this.ptaMessage = const Value.absent(),
    this.ptaCheckedAt = const Value.absent(),
    this.note = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : imei = Value(imei),
       dutyStatus = Value(dutyStatus),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<CheckRow> custom({
    Expression<int>? id,
    Expression<String>? imei,
    Expression<int>? batchId,
    Expression<String>? dutyStatus,
    Expression<double>? totalPkr,
    Expression<String>? totalText,
    Expression<String>? deviceJson,
    Expression<String>? ptaStatus,
    Expression<String>? ptaMessage,
    Expression<DateTime>? ptaCheckedAt,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (imei != null) 'imei': imei,
      if (batchId != null) 'batch_id': batchId,
      if (dutyStatus != null) 'duty_status': dutyStatus,
      if (totalPkr != null) 'total_pkr': totalPkr,
      if (totalText != null) 'total_text': totalText,
      if (deviceJson != null) 'device_json': deviceJson,
      if (ptaStatus != null) 'pta_status': ptaStatus,
      if (ptaMessage != null) 'pta_message': ptaMessage,
      if (ptaCheckedAt != null) 'pta_checked_at': ptaCheckedAt,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ChecksCompanion copyWith({
    Value<int>? id,
    Value<String>? imei,
    Value<int?>? batchId,
    Value<String>? dutyStatus,
    Value<double?>? totalPkr,
    Value<String?>? totalText,
    Value<String?>? deviceJson,
    Value<String?>? ptaStatus,
    Value<String?>? ptaMessage,
    Value<DateTime?>? ptaCheckedAt,
    Value<String?>? note,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return ChecksCompanion(
      id: id ?? this.id,
      imei: imei ?? this.imei,
      batchId: batchId ?? this.batchId,
      dutyStatus: dutyStatus ?? this.dutyStatus,
      totalPkr: totalPkr ?? this.totalPkr,
      totalText: totalText ?? this.totalText,
      deviceJson: deviceJson ?? this.deviceJson,
      ptaStatus: ptaStatus ?? this.ptaStatus,
      ptaMessage: ptaMessage ?? this.ptaMessage,
      ptaCheckedAt: ptaCheckedAt ?? this.ptaCheckedAt,
      note: note ?? this.note,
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
    if (imei.present) {
      map['imei'] = Variable<String>(imei.value);
    }
    if (batchId.present) {
      map['batch_id'] = Variable<int>(batchId.value);
    }
    if (dutyStatus.present) {
      map['duty_status'] = Variable<String>(dutyStatus.value);
    }
    if (totalPkr.present) {
      map['total_pkr'] = Variable<double>(totalPkr.value);
    }
    if (totalText.present) {
      map['total_text'] = Variable<String>(totalText.value);
    }
    if (deviceJson.present) {
      map['device_json'] = Variable<String>(deviceJson.value);
    }
    if (ptaStatus.present) {
      map['pta_status'] = Variable<String>(ptaStatus.value);
    }
    if (ptaMessage.present) {
      map['pta_message'] = Variable<String>(ptaMessage.value);
    }
    if (ptaCheckedAt.present) {
      map['pta_checked_at'] = Variable<DateTime>(ptaCheckedAt.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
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
    return (StringBuffer('ChecksCompanion(')
          ..write('id: $id, ')
          ..write('imei: $imei, ')
          ..write('batchId: $batchId, ')
          ..write('dutyStatus: $dutyStatus, ')
          ..write('totalPkr: $totalPkr, ')
          ..write('totalText: $totalText, ')
          ..write('deviceJson: $deviceJson, ')
          ..write('ptaStatus: $ptaStatus, ')
          ..write('ptaMessage: $ptaMessage, ')
          ..write('ptaCheckedAt: $ptaCheckedAt, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $DutyCacheTable extends DutyCache with TableInfo<$DutyCacheTable, DutyCacheRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DutyCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _imeiMeta = const VerificationMeta('imei');
  @override
  late final GeneratedColumn<String> imei = GeneratedColumn<String>(
    'imei',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta('payloadJson');
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta('fetchedAt');
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [imei, payloadJson, fetchedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'duty_cache';
  @override
  VerificationContext validateIntegrity(Insertable<DutyCacheRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('imei')) {
      context.handle(_imeiMeta, imei.isAcceptableOrUnknown(data['imei']!, _imeiMeta));
    } else if (isInserting) {
      context.missing(_imeiMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(_payloadJsonMeta, payloadJson.isAcceptableOrUnknown(data['payload_json']!, _payloadJsonMeta));
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('fetched_at')) {
      context.handle(_fetchedAtMeta, fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta));
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {imei};
  @override
  DutyCacheRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DutyCacheRow(
      imei: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}imei'])!,
      payloadJson: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}payload_json'])!,
      fetchedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}fetched_at'])!,
    );
  }

  @override
  $DutyCacheTable createAlias(String alias) {
    return $DutyCacheTable(attachedDatabase, alias);
  }
}

class DutyCacheRow extends DataClass implements Insertable<DutyCacheRow> {
  final String imei;
  final String payloadJson;
  final DateTime fetchedAt;
  const DutyCacheRow({required this.imei, required this.payloadJson, required this.fetchedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['imei'] = Variable<String>(imei);
    map['payload_json'] = Variable<String>(payloadJson);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    return map;
  }

  DutyCacheCompanion toCompanion(bool nullToAbsent) {
    return DutyCacheCompanion(imei: Value(imei), payloadJson: Value(payloadJson), fetchedAt: Value(fetchedAt));
  }

  factory DutyCacheRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DutyCacheRow(
      imei: serializer.fromJson<String>(json['imei']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'imei': serializer.toJson<String>(imei),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
    };
  }

  DutyCacheRow copyWith({String? imei, String? payloadJson, DateTime? fetchedAt}) => DutyCacheRow(
    imei: imei ?? this.imei,
    payloadJson: payloadJson ?? this.payloadJson,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  DutyCacheRow copyWithCompanion(DutyCacheCompanion data) {
    return DutyCacheRow(
      imei: data.imei.present ? data.imei.value : this.imei,
      payloadJson: data.payloadJson.present ? data.payloadJson.value : this.payloadJson,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DutyCacheRow(')
          ..write('imei: $imei, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(imei, payloadJson, fetchedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DutyCacheRow &&
          other.imei == this.imei &&
          other.payloadJson == this.payloadJson &&
          other.fetchedAt == this.fetchedAt);
}

class DutyCacheCompanion extends UpdateCompanion<DutyCacheRow> {
  final Value<String> imei;
  final Value<String> payloadJson;
  final Value<DateTime> fetchedAt;
  final Value<int> rowid;
  const DutyCacheCompanion({
    this.imei = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DutyCacheCompanion.insert({
    required String imei,
    required String payloadJson,
    required DateTime fetchedAt,
    this.rowid = const Value.absent(),
  }) : imei = Value(imei),
       payloadJson = Value(payloadJson),
       fetchedAt = Value(fetchedAt);
  static Insertable<DutyCacheRow> custom({
    Expression<String>? imei,
    Expression<String>? payloadJson,
    Expression<DateTime>? fetchedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (imei != null) 'imei': imei,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DutyCacheCompanion copyWith({
    Value<String>? imei,
    Value<String>? payloadJson,
    Value<DateTime>? fetchedAt,
    Value<int>? rowid,
  }) {
    return DutyCacheCompanion(
      imei: imei ?? this.imei,
      payloadJson: payloadJson ?? this.payloadJson,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (imei.present) {
      map['imei'] = Variable<String>(imei.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DutyCacheCompanion(')
          ..write('imei: $imei, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NewsCacheTable extends NewsCache with TableInfo<$NewsCacheTable, NewsCacheRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NewsCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _feedIdMeta = const VerificationMeta('feedId');
  @override
  late final GeneratedColumn<String> feedId = GeneratedColumn<String>(
    'feed_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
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
  static const VerificationMeta _linkMeta = const VerificationMeta('link');
  @override
  late final GeneratedColumn<String> link = GeneratedColumn<String>(
    'link',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _imageUrlMeta = const VerificationMeta('imageUrl');
  @override
  late final GeneratedColumn<String> imageUrl = GeneratedColumn<String>(
    'image_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _publishedAtMeta = const VerificationMeta('publishedAt');
  @override
  late final GeneratedColumn<DateTime> publishedAt = GeneratedColumn<DateTime>(
    'published_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta('fetchedAt');
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, feedId, source, title, link, imageUrl, publishedAt, fetchedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'news_cache';
  @override
  VerificationContext validateIntegrity(Insertable<NewsCacheRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('feed_id')) {
      context.handle(_feedIdMeta, feedId.isAcceptableOrUnknown(data['feed_id']!, _feedIdMeta));
    } else if (isInserting) {
      context.missing(_feedIdMeta);
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta, source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('link')) {
      context.handle(_linkMeta, link.isAcceptableOrUnknown(data['link']!, _linkMeta));
    } else if (isInserting) {
      context.missing(_linkMeta);
    }
    if (data.containsKey('image_url')) {
      context.handle(_imageUrlMeta, imageUrl.isAcceptableOrUnknown(data['image_url']!, _imageUrlMeta));
    }
    if (data.containsKey('published_at')) {
      context.handle(_publishedAtMeta, publishedAt.isAcceptableOrUnknown(data['published_at']!, _publishedAtMeta));
    } else if (isInserting) {
      context.missing(_publishedAtMeta);
    }
    if (data.containsKey('fetched_at')) {
      context.handle(_fetchedAtMeta, fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta));
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NewsCacheRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NewsCacheRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      feedId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}feed_id'])!,
      source: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      link: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}link'])!,
      imageUrl: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}image_url']),
      publishedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}published_at'])!,
      fetchedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}fetched_at'])!,
    );
  }

  @override
  $NewsCacheTable createAlias(String alias) {
    return $NewsCacheTable(attachedDatabase, alias);
  }
}

class NewsCacheRow extends DataClass implements Insertable<NewsCacheRow> {
  final String id;
  final String feedId;
  final String source;
  final String title;
  final String link;
  final String? imageUrl;
  final DateTime publishedAt;
  final DateTime fetchedAt;
  const NewsCacheRow({
    required this.id,
    required this.feedId,
    required this.source,
    required this.title,
    required this.link,
    this.imageUrl,
    required this.publishedAt,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['feed_id'] = Variable<String>(feedId);
    map['source'] = Variable<String>(source);
    map['title'] = Variable<String>(title);
    map['link'] = Variable<String>(link);
    if (!nullToAbsent || imageUrl != null) {
      map['image_url'] = Variable<String>(imageUrl);
    }
    map['published_at'] = Variable<DateTime>(publishedAt);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    return map;
  }

  NewsCacheCompanion toCompanion(bool nullToAbsent) {
    return NewsCacheCompanion(
      id: Value(id),
      feedId: Value(feedId),
      source: Value(source),
      title: Value(title),
      link: Value(link),
      imageUrl: imageUrl == null && nullToAbsent ? const Value.absent() : Value(imageUrl),
      publishedAt: Value(publishedAt),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory NewsCacheRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NewsCacheRow(
      id: serializer.fromJson<String>(json['id']),
      feedId: serializer.fromJson<String>(json['feedId']),
      source: serializer.fromJson<String>(json['source']),
      title: serializer.fromJson<String>(json['title']),
      link: serializer.fromJson<String>(json['link']),
      imageUrl: serializer.fromJson<String?>(json['imageUrl']),
      publishedAt: serializer.fromJson<DateTime>(json['publishedAt']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'feedId': serializer.toJson<String>(feedId),
      'source': serializer.toJson<String>(source),
      'title': serializer.toJson<String>(title),
      'link': serializer.toJson<String>(link),
      'imageUrl': serializer.toJson<String?>(imageUrl),
      'publishedAt': serializer.toJson<DateTime>(publishedAt),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
    };
  }

  NewsCacheRow copyWith({
    String? id,
    String? feedId,
    String? source,
    String? title,
    String? link,
    Value<String?> imageUrl = const Value.absent(),
    DateTime? publishedAt,
    DateTime? fetchedAt,
  }) => NewsCacheRow(
    id: id ?? this.id,
    feedId: feedId ?? this.feedId,
    source: source ?? this.source,
    title: title ?? this.title,
    link: link ?? this.link,
    imageUrl: imageUrl.present ? imageUrl.value : this.imageUrl,
    publishedAt: publishedAt ?? this.publishedAt,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  NewsCacheRow copyWithCompanion(NewsCacheCompanion data) {
    return NewsCacheRow(
      id: data.id.present ? data.id.value : this.id,
      feedId: data.feedId.present ? data.feedId.value : this.feedId,
      source: data.source.present ? data.source.value : this.source,
      title: data.title.present ? data.title.value : this.title,
      link: data.link.present ? data.link.value : this.link,
      imageUrl: data.imageUrl.present ? data.imageUrl.value : this.imageUrl,
      publishedAt: data.publishedAt.present ? data.publishedAt.value : this.publishedAt,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NewsCacheRow(')
          ..write('id: $id, ')
          ..write('feedId: $feedId, ')
          ..write('source: $source, ')
          ..write('title: $title, ')
          ..write('link: $link, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, feedId, source, title, link, imageUrl, publishedAt, fetchedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NewsCacheRow &&
          other.id == this.id &&
          other.feedId == this.feedId &&
          other.source == this.source &&
          other.title == this.title &&
          other.link == this.link &&
          other.imageUrl == this.imageUrl &&
          other.publishedAt == this.publishedAt &&
          other.fetchedAt == this.fetchedAt);
}

class NewsCacheCompanion extends UpdateCompanion<NewsCacheRow> {
  final Value<String> id;
  final Value<String> feedId;
  final Value<String> source;
  final Value<String> title;
  final Value<String> link;
  final Value<String?> imageUrl;
  final Value<DateTime> publishedAt;
  final Value<DateTime> fetchedAt;
  final Value<int> rowid;
  const NewsCacheCompanion({
    this.id = const Value.absent(),
    this.feedId = const Value.absent(),
    this.source = const Value.absent(),
    this.title = const Value.absent(),
    this.link = const Value.absent(),
    this.imageUrl = const Value.absent(),
    this.publishedAt = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NewsCacheCompanion.insert({
    required String id,
    required String feedId,
    required String source,
    required String title,
    required String link,
    this.imageUrl = const Value.absent(),
    required DateTime publishedAt,
    required DateTime fetchedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       feedId = Value(feedId),
       source = Value(source),
       title = Value(title),
       link = Value(link),
       publishedAt = Value(publishedAt),
       fetchedAt = Value(fetchedAt);
  static Insertable<NewsCacheRow> custom({
    Expression<String>? id,
    Expression<String>? feedId,
    Expression<String>? source,
    Expression<String>? title,
    Expression<String>? link,
    Expression<String>? imageUrl,
    Expression<DateTime>? publishedAt,
    Expression<DateTime>? fetchedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (feedId != null) 'feed_id': feedId,
      if (source != null) 'source': source,
      if (title != null) 'title': title,
      if (link != null) 'link': link,
      if (imageUrl != null) 'image_url': imageUrl,
      if (publishedAt != null) 'published_at': publishedAt,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NewsCacheCompanion copyWith({
    Value<String>? id,
    Value<String>? feedId,
    Value<String>? source,
    Value<String>? title,
    Value<String>? link,
    Value<String?>? imageUrl,
    Value<DateTime>? publishedAt,
    Value<DateTime>? fetchedAt,
    Value<int>? rowid,
  }) {
    return NewsCacheCompanion(
      id: id ?? this.id,
      feedId: feedId ?? this.feedId,
      source: source ?? this.source,
      title: title ?? this.title,
      link: link ?? this.link,
      imageUrl: imageUrl ?? this.imageUrl,
      publishedAt: publishedAt ?? this.publishedAt,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (feedId.present) {
      map['feed_id'] = Variable<String>(feedId.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (link.present) {
      map['link'] = Variable<String>(link.value);
    }
    if (imageUrl.present) {
      map['image_url'] = Variable<String>(imageUrl.value);
    }
    if (publishedAt.present) {
      map['published_at'] = Variable<DateTime>(publishedAt.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NewsCacheCompanion(')
          ..write('id: $id, ')
          ..write('feedId: $feedId, ')
          ..write('source: $source, ')
          ..write('title: $title, ')
          ..write('link: $link, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $BatchesTable batches = $BatchesTable(this);
  late final $ChecksTable checks = $ChecksTable(this);
  late final $DutyCacheTable dutyCache = $DutyCacheTable(this);
  late final $NewsCacheTable newsCache = $NewsCacheTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [batches, checks, dutyCache, newsCache];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName('batches', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('checks', kind: UpdateKind.update)],
    ),
  ]);
}

typedef $$BatchesTableCreateCompanionBuilder = BatchesCompanion Function({
  Value<int> id,
  required String name,
  required DateTime createdAt,
});
typedef $$BatchesTableUpdateCompanionBuilder = BatchesCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<DateTime> createdAt,
});

final class $$BatchesTableReferences extends BaseReferences<_$AppDatabase, $BatchesTable, BatchRow> {
  $$BatchesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ChecksTable, List<CheckRow>> _checksRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.checks, aliasName: 'batches__id__checks__batch_id');

  $$ChecksTableProcessedTableManager get checksRefs {
    final manager = $$ChecksTableTableManager(
      $_db,
      $_db.checks,
    ).filter((f) => f.batchId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_checksRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$BatchesTableFilterComposer extends Composer<_$AppDatabase, $BatchesTable> {
  $$BatchesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  Expression<bool> checksRefs(Expression<bool> Function($$ChecksTableFilterComposer f) f) {
    final $$ChecksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.checks,
      getReferencedColumn: (t) => t.batchId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ChecksTableFilterComposer(
            $db: $db,
            $table: $db.checks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BatchesTableOrderingComposer extends Composer<_$AppDatabase, $BatchesTable> {
  $$BatchesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$BatchesTableAnnotationComposer extends Composer<_$AppDatabase, $BatchesTable> {
  $$BatchesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> checksRefs<T extends Object>(Expression<T> Function($$ChecksTableAnnotationComposer a) f) {
    final $$ChecksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.checks,
      getReferencedColumn: (t) => t.batchId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ChecksTableAnnotationComposer(
            $db: $db,
            $table: $db.checks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BatchesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BatchesTable,
          BatchRow,
          $$BatchesTableFilterComposer,
          $$BatchesTableOrderingComposer,
          $$BatchesTableAnnotationComposer,
          $$BatchesTableCreateCompanionBuilder,
          $$BatchesTableUpdateCompanionBuilder,
          (BatchRow, $$BatchesTableReferences),
          BatchRow,
          PrefetchHooks Function({bool checksRefs})
        > {
  $$BatchesTableTableManager(_$AppDatabase db, $BatchesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BatchesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BatchesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BatchesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) => BatchesCompanion(id: id, name: name, createdAt: createdAt),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            required DateTime createdAt,
          }) => BatchesCompanion.insert(id: id, name: name, createdAt: createdAt),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$BatchesTable, BatchRow>(table), $$BatchesTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({checksRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (checksRefs) db.checks],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (checksRefs)
                    await $_getPrefetchedDataByColumns<BatchRow, $BatchesTable, CheckRow, $ChecksTable>(
                      currentTable: table,
                      referencedTable: $$BatchesTableReferences._checksRefsTable(db),
                      managerFromTypedResult: (p0) => $$BatchesTableReferences(db, table, p0).checksRefs,
                      currentColumn: 'id',
                      referencedColumn: 'batch_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$BatchesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BatchesTable,
      BatchRow,
      $$BatchesTableFilterComposer,
      $$BatchesTableOrderingComposer,
      $$BatchesTableAnnotationComposer,
      $$BatchesTableCreateCompanionBuilder,
      $$BatchesTableUpdateCompanionBuilder,
      (BatchRow, $$BatchesTableReferences),
      BatchRow,
      PrefetchHooks Function({bool checksRefs})
    >;
typedef $$ChecksTableCreateCompanionBuilder = ChecksCompanion Function({
  Value<int> id,
  required String imei,
  Value<int?> batchId,
  required String dutyStatus,
  Value<double?> totalPkr,
  Value<String?> totalText,
  Value<String?> deviceJson,
  Value<String?> ptaStatus,
  Value<String?> ptaMessage,
  Value<DateTime?> ptaCheckedAt,
  Value<String?> note,
  required DateTime createdAt,
  required DateTime updatedAt,
});
typedef $$ChecksTableUpdateCompanionBuilder = ChecksCompanion Function({
  Value<int> id,
  Value<String> imei,
  Value<int?> batchId,
  Value<String> dutyStatus,
  Value<double?> totalPkr,
  Value<String?> totalText,
  Value<String?> deviceJson,
  Value<String?> ptaStatus,
  Value<String?> ptaMessage,
  Value<DateTime?> ptaCheckedAt,
  Value<String?> note,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});

final class $$ChecksTableReferences extends BaseReferences<_$AppDatabase, $ChecksTable, CheckRow> {
  $$ChecksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BatchesTable _batchIdTable(_$AppDatabase db) => db.batches.createAlias('checks__batch_id__batches__id');

  $$BatchesTableProcessedTableManager? get batchId {
    final $_column = $_itemColumn<int>('batch_id');
    if ($_column == null) return null;
    final manager = $$BatchesTableTableManager($_db, $_db.batches).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_batchIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ChecksTableFilterComposer extends Composer<_$AppDatabase, $ChecksTable> {
  $$ChecksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get imei => $composableBuilder(column: $table.imei, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dutyStatus =>
      $composableBuilder(column: $table.dutyStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get totalPkr =>
      $composableBuilder(column: $table.totalPkr, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get totalText =>
      $composableBuilder(column: $table.totalText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deviceJson =>
      $composableBuilder(column: $table.deviceJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ptaStatus =>
      $composableBuilder(column: $table.ptaStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ptaMessage =>
      $composableBuilder(column: $table.ptaMessage, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get ptaCheckedAt =>
      $composableBuilder(column: $table.ptaCheckedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  $$BatchesTableFilterComposer get batchId {
    final $$BatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.batchId,
      referencedTable: $db.batches,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BatchesTableFilterComposer(
            $db: $db,
            $table: $db.batches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChecksTableOrderingComposer extends Composer<_$AppDatabase, $ChecksTable> {
  $$ChecksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get imei =>
      $composableBuilder(column: $table.imei, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dutyStatus =>
      $composableBuilder(column: $table.dutyStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get totalPkr =>
      $composableBuilder(column: $table.totalPkr, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get totalText =>
      $composableBuilder(column: $table.totalText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deviceJson =>
      $composableBuilder(column: $table.deviceJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ptaStatus =>
      $composableBuilder(column: $table.ptaStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ptaMessage =>
      $composableBuilder(column: $table.ptaMessage, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get ptaCheckedAt =>
      $composableBuilder(column: $table.ptaCheckedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  $$BatchesTableOrderingComposer get batchId {
    final $$BatchesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.batchId,
      referencedTable: $db.batches,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BatchesTableOrderingComposer(
            $db: $db,
            $table: $db.batches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChecksTableAnnotationComposer extends Composer<_$AppDatabase, $ChecksTable> {
  $$ChecksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get imei => $composableBuilder(column: $table.imei, builder: (column) => column);

  GeneratedColumn<String> get dutyStatus => $composableBuilder(column: $table.dutyStatus, builder: (column) => column);

  GeneratedColumn<double> get totalPkr => $composableBuilder(column: $table.totalPkr, builder: (column) => column);

  GeneratedColumn<String> get totalText => $composableBuilder(column: $table.totalText, builder: (column) => column);

  GeneratedColumn<String> get deviceJson => $composableBuilder(column: $table.deviceJson, builder: (column) => column);

  GeneratedColumn<String> get ptaStatus => $composableBuilder(column: $table.ptaStatus, builder: (column) => column);

  GeneratedColumn<String> get ptaMessage => $composableBuilder(column: $table.ptaMessage, builder: (column) => column);

  GeneratedColumn<DateTime> get ptaCheckedAt =>
      $composableBuilder(column: $table.ptaCheckedAt, builder: (column) => column);

  GeneratedColumn<String> get note => $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$BatchesTableAnnotationComposer get batchId {
    final $$BatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.batchId,
      referencedTable: $db.batches,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.batches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChecksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ChecksTable,
          CheckRow,
          $$ChecksTableFilterComposer,
          $$ChecksTableOrderingComposer,
          $$ChecksTableAnnotationComposer,
          $$ChecksTableCreateCompanionBuilder,
          $$ChecksTableUpdateCompanionBuilder,
          (CheckRow, $$ChecksTableReferences),
          CheckRow,
          PrefetchHooks Function({bool batchId})
        > {
  $$ChecksTableTableManager(_$AppDatabase db, $ChecksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ChecksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ChecksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ChecksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> imei = const Value.absent(),
                Value<int?> batchId = const Value.absent(),
                Value<String> dutyStatus = const Value.absent(),
                Value<double?> totalPkr = const Value.absent(),
                Value<String?> totalText = const Value.absent(),
                Value<String?> deviceJson = const Value.absent(),
                Value<String?> ptaStatus = const Value.absent(),
                Value<String?> ptaMessage = const Value.absent(),
                Value<DateTime?> ptaCheckedAt = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => ChecksCompanion(
                id: id,
                imei: imei,
                batchId: batchId,
                dutyStatus: dutyStatus,
                totalPkr: totalPkr,
                totalText: totalText,
                deviceJson: deviceJson,
                ptaStatus: ptaStatus,
                ptaMessage: ptaMessage,
                ptaCheckedAt: ptaCheckedAt,
                note: note,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String imei,
                Value<int?> batchId = const Value.absent(),
                required String dutyStatus,
                Value<double?> totalPkr = const Value.absent(),
                Value<String?> totalText = const Value.absent(),
                Value<String?> deviceJson = const Value.absent(),
                Value<String?> ptaStatus = const Value.absent(),
                Value<String?> ptaMessage = const Value.absent(),
                Value<DateTime?> ptaCheckedAt = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
              }) => ChecksCompanion.insert(
                id: id,
                imei: imei,
                batchId: batchId,
                dutyStatus: dutyStatus,
                totalPkr: totalPkr,
                totalText: totalText,
                deviceJson: deviceJson,
                ptaStatus: ptaStatus,
                ptaMessage: ptaMessage,
                ptaCheckedAt: ptaCheckedAt,
                note: note,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$ChecksTable, CheckRow>(table), $$ChecksTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({batchId = false}) {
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
                    if (batchId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.batchId,
                        referencedTable: $$ChecksTableReferences._batchIdTable(db),
                        referencedColumn: $$ChecksTableReferences._batchIdTable(db).id,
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

typedef $$ChecksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ChecksTable,
      CheckRow,
      $$ChecksTableFilterComposer,
      $$ChecksTableOrderingComposer,
      $$ChecksTableAnnotationComposer,
      $$ChecksTableCreateCompanionBuilder,
      $$ChecksTableUpdateCompanionBuilder,
      (CheckRow, $$ChecksTableReferences),
      CheckRow,
      PrefetchHooks Function({bool batchId})
    >;
typedef $$DutyCacheTableCreateCompanionBuilder = DutyCacheCompanion Function({
  required String imei,
  required String payloadJson,
  required DateTime fetchedAt,
  Value<int> rowid,
});
typedef $$DutyCacheTableUpdateCompanionBuilder = DutyCacheCompanion Function({
  Value<String> imei,
  Value<String> payloadJson,
  Value<DateTime> fetchedAt,
  Value<int> rowid,
});

class $$DutyCacheTableFilterComposer extends Composer<_$AppDatabase, $DutyCacheTable> {
  $$DutyCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get imei => $composableBuilder(column: $table.imei, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get payloadJson =>
      $composableBuilder(column: $table.payloadJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => ColumnFilters(column));
}

class $$DutyCacheTableOrderingComposer extends Composer<_$AppDatabase, $DutyCacheTable> {
  $$DutyCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get imei =>
      $composableBuilder(column: $table.imei, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payloadJson =>
      $composableBuilder(column: $table.payloadJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => ColumnOrderings(column));
}

class $$DutyCacheTableAnnotationComposer extends Composer<_$AppDatabase, $DutyCacheTable> {
  $$DutyCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get imei => $composableBuilder(column: $table.imei, builder: (column) => column);

  GeneratedColumn<String> get payloadJson =>
      $composableBuilder(column: $table.payloadJson, builder: (column) => column);

  GeneratedColumn<DateTime> get fetchedAt => $composableBuilder(column: $table.fetchedAt, builder: (column) => column);
}

class $$DutyCacheTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DutyCacheTable,
          DutyCacheRow,
          $$DutyCacheTableFilterComposer,
          $$DutyCacheTableOrderingComposer,
          $$DutyCacheTableAnnotationComposer,
          $$DutyCacheTableCreateCompanionBuilder,
          $$DutyCacheTableUpdateCompanionBuilder,
          (DutyCacheRow, BaseReferences<_$AppDatabase, $DutyCacheTable, DutyCacheRow>),
          DutyCacheRow,
          PrefetchHooks Function()
        > {
  $$DutyCacheTableTableManager(_$AppDatabase db, $DutyCacheTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$DutyCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$DutyCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$DutyCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> imei = const Value.absent(),
            Value<String> payloadJson = const Value.absent(),
            Value<DateTime> fetchedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => DutyCacheCompanion(imei: imei, payloadJson: payloadJson, fetchedAt: fetchedAt, rowid: rowid),
          createCompanionCallback: ({
            required String imei,
            required String payloadJson,
            required DateTime fetchedAt,
            Value<int> rowid = const Value.absent(),
          }) => DutyCacheCompanion.insert(imei: imei, payloadJson: payloadJson, fetchedAt: fetchedAt, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DutyCacheTable, DutyCacheRow>(table),
                  BaseReferences<_$AppDatabase, $DutyCacheTable, DutyCacheRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DutyCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DutyCacheTable,
      DutyCacheRow,
      $$DutyCacheTableFilterComposer,
      $$DutyCacheTableOrderingComposer,
      $$DutyCacheTableAnnotationComposer,
      $$DutyCacheTableCreateCompanionBuilder,
      $$DutyCacheTableUpdateCompanionBuilder,
      (DutyCacheRow, BaseReferences<_$AppDatabase, $DutyCacheTable, DutyCacheRow>),
      DutyCacheRow,
      PrefetchHooks Function()
    >;
typedef $$NewsCacheTableCreateCompanionBuilder = NewsCacheCompanion Function({
  required String id,
  required String feedId,
  required String source,
  required String title,
  required String link,
  Value<String?> imageUrl,
  required DateTime publishedAt,
  required DateTime fetchedAt,
  Value<int> rowid,
});
typedef $$NewsCacheTableUpdateCompanionBuilder = NewsCacheCompanion Function({
  Value<String> id,
  Value<String> feedId,
  Value<String> source,
  Value<String> title,
  Value<String> link,
  Value<String?> imageUrl,
  Value<DateTime> publishedAt,
  Value<DateTime> fetchedAt,
  Value<int> rowid,
});

class $$NewsCacheTableFilterComposer extends Composer<_$AppDatabase, $NewsCacheTable> {
  $$NewsCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get feedId =>
      $composableBuilder(column: $table.feedId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get link => $composableBuilder(column: $table.link, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get imageUrl =>
      $composableBuilder(column: $table.imageUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get publishedAt =>
      $composableBuilder(column: $table.publishedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => ColumnFilters(column));
}

class $$NewsCacheTableOrderingComposer extends Composer<_$AppDatabase, $NewsCacheTable> {
  $$NewsCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get feedId =>
      $composableBuilder(column: $table.feedId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get link =>
      $composableBuilder(column: $table.link, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get imageUrl =>
      $composableBuilder(column: $table.imageUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get publishedAt =>
      $composableBuilder(column: $table.publishedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => ColumnOrderings(column));
}

class $$NewsCacheTableAnnotationComposer extends Composer<_$AppDatabase, $NewsCacheTable> {
  $$NewsCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get feedId => $composableBuilder(column: $table.feedId, builder: (column) => column);

  GeneratedColumn<String> get source => $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get link => $composableBuilder(column: $table.link, builder: (column) => column);

  GeneratedColumn<String> get imageUrl => $composableBuilder(column: $table.imageUrl, builder: (column) => column);

  GeneratedColumn<DateTime> get publishedAt =>
      $composableBuilder(column: $table.publishedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get fetchedAt => $composableBuilder(column: $table.fetchedAt, builder: (column) => column);
}

class $$NewsCacheTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NewsCacheTable,
          NewsCacheRow,
          $$NewsCacheTableFilterComposer,
          $$NewsCacheTableOrderingComposer,
          $$NewsCacheTableAnnotationComposer,
          $$NewsCacheTableCreateCompanionBuilder,
          $$NewsCacheTableUpdateCompanionBuilder,
          (NewsCacheRow, BaseReferences<_$AppDatabase, $NewsCacheTable, NewsCacheRow>),
          NewsCacheRow,
          PrefetchHooks Function()
        > {
  $$NewsCacheTableTableManager(_$AppDatabase db, $NewsCacheTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$NewsCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$NewsCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$NewsCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> feedId = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> link = const Value.absent(),
                Value<String?> imageUrl = const Value.absent(),
                Value<DateTime> publishedAt = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NewsCacheCompanion(
                id: id,
                feedId: feedId,
                source: source,
                title: title,
                link: link,
                imageUrl: imageUrl,
                publishedAt: publishedAt,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String feedId,
                required String source,
                required String title,
                required String link,
                Value<String?> imageUrl = const Value.absent(),
                required DateTime publishedAt,
                required DateTime fetchedAt,
                Value<int> rowid = const Value.absent(),
              }) => NewsCacheCompanion.insert(
                id: id,
                feedId: feedId,
                source: source,
                title: title,
                link: link,
                imageUrl: imageUrl,
                publishedAt: publishedAt,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NewsCacheTable, NewsCacheRow>(table),
                  BaseReferences<_$AppDatabase, $NewsCacheTable, NewsCacheRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NewsCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NewsCacheTable,
      NewsCacheRow,
      $$NewsCacheTableFilterComposer,
      $$NewsCacheTableOrderingComposer,
      $$NewsCacheTableAnnotationComposer,
      $$NewsCacheTableCreateCompanionBuilder,
      $$NewsCacheTableUpdateCompanionBuilder,
      (NewsCacheRow, BaseReferences<_$AppDatabase, $NewsCacheTable, NewsCacheRow>),
      NewsCacheRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$BatchesTableTableManager get batches => $$BatchesTableTableManager(_db, _db.batches);
  $$ChecksTableTableManager get checks => $$ChecksTableTableManager(_db, _db.checks);
  $$DutyCacheTableTableManager get dutyCache => $$DutyCacheTableTableManager(_db, _db.dutyCache);
  $$NewsCacheTableTableManager get newsCache => $$NewsCacheTableTableManager(_db, _db.newsCache);
}
