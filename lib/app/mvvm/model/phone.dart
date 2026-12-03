/// One row of `assets/data/phones.json` (spec §5.7).
class Phone {
  const Phone({
    required this.id,
    required this.brand,
    required this.model,
    this.storage,
    this.year,
    required this.usd,
    this.pricePkr,
    this.estimate = false,
  });

  factory Phone.fromJson(Map<String, dynamic> json) => Phone(
    id: json['id'] as String,
    brand: json['brand'] as String,
    model: json['model'] as String,
    storage: json['storage'] as String?,
    year: (json['year'] as num?)?.toInt(),
    usd: (json['usd'] as num).toDouble(),
    pricePkr: (json['pricePkr'] as num?)?.toInt(),
    estimate: json['estimate'] as bool? ?? false,
  );

  final String id;
  final String brand;

  /// Model name without the brand, e.g. `iPhone 16 Pro`, `Galaxy S25 Ultra`.
  final String model;

  /// Storage variant the value applies to (`128GB`); null when the value is per model.
  final String? storage;

  /// Launch year.
  final int? year;

  /// Customs value in US$ that FBR/PTA uses for the tax slab.
  final double usd;

  /// Typical Pakistan market price in rupees, when known.
  final int? pricePkr;

  /// True when [usd] is our estimate rather than a published FBR value.
  final bool estimate;

  /// `Apple iPhone 16 Pro 128GB`.
  String get displayName => [brand, model, ?storage].join(' ');

  Map<String, dynamic> toJson() => {
    'id': id,
    'brand': brand,
    'model': model,
    'storage': storage,
    'year': year,
    'usd': usd,
    'pricePkr': pricePkr,
    'estimate': estimate,
  };

  @override
  bool operator ==(Object other) =>
      other is Phone &&
      other.id == id &&
      other.brand == brand &&
      other.model == model &&
      other.storage == storage &&
      other.year == year &&
      other.usd == usd &&
      other.pricePkr == pricePkr &&
      other.estimate == estimate;

  @override
  int get hashCode => Object.hash(id, brand, model, storage, year, usd, pricePkr, estimate);

  @override
  String toString() => 'Phone($id, \$$usd${estimate ? ' est.' : ''})';
}
