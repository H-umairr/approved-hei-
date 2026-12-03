import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Device details WeBOC returns with a found record.
@immutable
class DeviceInfo {
  const DeviceInfo({this.tac, this.brand, this.productDescription, this.marketingName, this.manufacturer, this.model});

  factory DeviceInfo.fromJson(Map<String, dynamic> j) => DeviceInfo(
    tac: j['tac'] as String?,
    brand: j['brand'] as String?,
    productDescription: j['productDescription'] as String?,
    marketingName: j['marketingName'] as String?,
    manufacturer: j['manufacturer'] as String?,
    model: j['model'] as String?,
  );

  final String? tac;
  final String? brand;
  final String? productDescription;
  final String? marketingName;
  final String? manufacturer;
  final String? model;

  static bool _real(String? v) => v != null && v.trim().isNotEmpty && v.trim().toLowerCase() != 'not known';

  /// Best human name: "Apple iPhone 16 Pro", "Nokia N900", or null.
  String? get displayName {
    final name = _real(marketingName) ? marketingName!.trim() : (_real(model) ? model!.trim() : null);
    if (name == null) return null;
    final maker = _real(brand) ? brand!.trim() : (_real(manufacturer) ? manufacturer!.split(' ').first.trim() : null);
    if (maker == null || name.toLowerCase().startsWith(maker.toLowerCase())) return name;
    return '$maker $name';
  }

  Map<String, dynamic> toJson() => {
    'tac': tac,
    'brand': brand,
    'productDescription': productDescription,
    'marketingName': marketingName,
    'manufacturer': manufacturer,
    'model': model,
  };

  String encode() => jsonEncode(toJson());
  static DeviceInfo? decode(String? s) => s == null ? null : DeviceInfo.fromJson(jsonDecode(s) as Map<String, dynamic>);

  @override
  bool operator ==(Object other) => other is DeviceInfo && other.encode() == encode();
  @override
  int get hashCode => encode().hashCode;
}

/// WeBOC answer for one IMEI: a duty total with device info, or no record.
@immutable
sealed class DutyResult {
  const DutyResult();

  Map<String, dynamic> toJson();
  String encode() => jsonEncode(toJson());

  static DutyResult fromJson(Map<String, dynamic> j) => j['status'] == 'FOUND'
      ? DutyFound(
          totalPkr: (j['totalPkr'] as num?)?.toDouble(),
          totalText: j['totalText'] as String,
          device: DeviceInfo.fromJson((j['device'] as Map).cast<String, dynamic>()),
        )
      : DutyNotFound(j['message'] as String? ?? 'No Record Found.');

  static DutyResult decode(String s) => fromJson(jsonDecode(s) as Map<String, dynamic>);
}

final class DutyFound extends DutyResult {
  const DutyFound({required this.totalPkr, required this.totalText, required this.device});

  /// Parsed from [totalText]; null if WeBOC printed something unexpected.
  final double? totalPkr;

  /// As WeBOC printed it, e.g. `PKR 5784.0000/-`.
  final String totalText;
  final DeviceInfo device;

  @override
  Map<String, dynamic> toJson() => {
    'status': 'FOUND',
    'totalPkr': totalPkr,
    'totalText': totalText,
    'device': device.toJson(),
  };

  @override
  bool operator ==(Object other) => other is DutyFound && other.encode() == encode();
  @override
  int get hashCode => encode().hashCode;
}

final class DutyNotFound extends DutyResult {
  const DutyNotFound([this.message = 'No Record Found.']);
  final String message;

  @override
  Map<String, dynamic> toJson() => {'status': 'NOT_FOUND', 'message': message};

  @override
  bool operator ==(Object other) => other is DutyNotFound && other.message == message;
  @override
  int get hashCode => message.hashCode;
}
