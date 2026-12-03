import 'package:flutter/foundation.dart';

import 'duty_result.dart';
import 'pta_status.dart';

/// Where the WeBOC part of a check stands.
enum DutyStatus { pending, found, notFound, failed }

/// One IMEI check as saved in history (spec §5.9).
@immutable
class CheckRecord {
  const CheckRecord({
    required this.id,
    required this.imei,
    required this.dutyStatus,
    required this.createdAt,
    required this.updatedAt,
    this.batchId,
    this.totalPkr,
    this.totalText,
    this.device,
    this.ptaStatus,
    this.ptaMessage,
    this.ptaCheckedAt,
    this.note,
    this.fromCache = false,
    this.cachedAt,
  });

  final int id;
  final String imei;
  final int? batchId;
  final DutyStatus dutyStatus;
  final double? totalPkr;
  final String? totalText;
  final DeviceInfo? device;
  final PtaStatus? ptaStatus;
  final String? ptaMessage;
  final DateTime? ptaCheckedAt;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// True when the duty came from the 24 h cache (not persisted).
  final bool fromCache;

  /// When the cached WeBOC answer was fetched; set with [fromCache] (not persisted).
  final DateTime? cachedAt;

  /// True when the answer is an old copy shown because the network failed.
  bool get isStale => fromCache && cachedAt != null && DateTime.now().difference(cachedAt!) > const Duration(hours: 24);

  String? get deviceName => device?.displayName;

  DutyResult? get duty => switch (dutyStatus) {
    DutyStatus.found => DutyFound(totalPkr: totalPkr, totalText: totalText ?? '', device: device ?? const DeviceInfo()),
    DutyStatus.notFound => const DutyNotFound(),
    _ => null,
  };

  CheckRecord copyWith({
    DutyStatus? dutyStatus,
    double? totalPkr,
    String? totalText,
    DeviceInfo? device,
    PtaStatus? ptaStatus,
    String? ptaMessage,
    DateTime? ptaCheckedAt,
    String? note,
    bool clearNote = false,
    DateTime? updatedAt,
    bool? fromCache,
    DateTime? cachedAt,
  }) => CheckRecord(
    id: id,
    imei: imei,
    batchId: batchId,
    dutyStatus: dutyStatus ?? this.dutyStatus,
    totalPkr: totalPkr ?? this.totalPkr,
    totalText: totalText ?? this.totalText,
    device: device ?? this.device,
    ptaStatus: ptaStatus ?? this.ptaStatus,
    ptaMessage: ptaMessage ?? this.ptaMessage,
    ptaCheckedAt: ptaCheckedAt ?? this.ptaCheckedAt,
    note: clearNote ? null : (note ?? this.note),
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    fromCache: fromCache ?? this.fromCache,
    cachedAt: cachedAt ?? this.cachedAt,
  );

  @override
  bool operator ==(Object other) =>
      other is CheckRecord &&
      other.id == id &&
      other.dutyStatus == dutyStatus &&
      other.totalPkr == totalPkr &&
      other.ptaStatus == ptaStatus &&
      other.ptaMessage == ptaMessage &&
      other.note == note &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, dutyStatus, totalPkr, ptaStatus, ptaMessage, note, updatedAt);
}

/// A named group of checks from batch scanning.
@immutable
class Batch {
  const Batch({required this.id, required this.name, required this.createdAt});
  final int id;
  final String name;
  final DateTime createdAt;
}
