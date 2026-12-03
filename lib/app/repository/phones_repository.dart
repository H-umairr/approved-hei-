import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mvvm/model/phone.dart';
import '../mvvm/model/result.dart';

/// The bundled phone list (spec §5.7): every phone plus the file's date and source note.
class PhoneCatalog {
  PhoneCatalog({required this.phones, this.updated, this.source = ''})
    : _byId = {for (final p in phones) p.id: p},
      brands = _brandsOf(phones);

  factory PhoneCatalog.fromJson(Map<String, dynamic> json) {
    final updated = json['updated'] as String?;
    return PhoneCatalog(
      phones: [for (final p in json['phones'] as List<dynamic>) Phone.fromJson(p as Map<String, dynamic>)],
      updated: updated == null ? null : DateTime.tryParse(updated),
      source: json['source'] as String? ?? '',
    );
  }

  final List<Phone> phones;

  /// When the file was last curated (`updated`).
  final DateTime? updated;

  /// Where the values come from (`source`).
  final String source;

  /// Brands in popularity order, then any others alphabetically.
  final List<String> brands;

  final Map<String, Phone> _byId;

  /// Market order for the brand chips.
  static const brandOrder = [
    'Apple',
    'Samsung',
    'Infinix',
    'Tecno',
    'Xiaomi',
    'Vivo',
    'Oppo',
    'Realme',
    'Itel',
    'Nokia',
    'Google',
    'OnePlus',
    'Honor',
    'Motorola',
  ];

  static List<String> _brandsOf(List<Phone> phones) {
    final present = {for (final p in phones) p.brand};
    final known = [
      for (final b in brandOrder)
        if (present.contains(b)) b,
    ];
    final rest = present.difference(known.toSet()).toList()..sort();
    return [...known, ...rest];
  }

  Phone? byId(String id) => _byId[id];

  /// Phones matching every word of [query] (brand, model or variant, any order,
  /// spaces optional: `s25ultra`, `iphone 16 pro 256`) and, when given, [brand].
  List<Phone> search(String query, {String? brand}) {
    final tokens = _norm(query).split(' ').where((t) => t.isNotEmpty).toList();
    return [
      for (final p in phones)
        if ((brand == null || p.brand == brand) && _matches(p, tokens)) p,
    ];
  }

  static bool _matches(Phone p, List<String> tokens) {
    if (tokens.isEmpty) return true;
    final hay = _norm('${p.brand} ${p.model} ${p.variant ?? ''}');
    final compact = hay.replaceAll(' ', '');
    return tokens.every((t) => hay.contains(t) || compact.contains(t));
  }

  static String _norm(String s) =>
      s.toLowerCase().replaceAll('+', ' plus ').replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

/// Loads `assets/data/phones.json` once and keeps it.
class PhonesRepository {
  PhonesRepository(this._bundle);

  static const assetPath = 'assets/data/phones.json';

  final AssetBundle _bundle;
  PhoneCatalog? _catalog;

  /// The catalog; read on first call, then served from memory. Never throws.
  Future<Result<PhoneCatalog>> load() async {
    final cached = _catalog;
    if (cached != null) return Ok(cached);
    try {
      final json = jsonDecode(await _bundle.loadString(assetPath)) as Map<String, dynamic>;
      return Ok(_catalog = PhoneCatalog.fromJson(json));
    } catch (e) {
      return Err(Failure.unknown('phones.json: $e'));
    }
  }
}

final phonesRepositoryProvider = Provider<PhonesRepository>((ref) => PhonesRepository(rootBundle));
