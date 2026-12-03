/// One row of `assets/data/phones.json` (spec §5.7).
///
/// JSON keys follow the spec (`variant`, `fbrValueUsd`, `releaseYear`,
/// `priceDate`); the older `storage`, `usd` and `year` keys are still read.
class Phone {
  const Phone({
    required this.id,
    required this.brand,
    required this.model,
    this.variant,
    this.year,
    required this.usd,
    this.pricePkr,
    this.priceDate,
    this.estimate = false,
    this.valueNote,
    this.featurePhone = false,
    this.image,
  });

  factory Phone.fromJson(Map<String, dynamic> json) {
    final priceDate = json['priceDate'] as String?;
    return Phone(
      id: json['id'] as String,
      brand: json['brand'] as String,
      model: json['model'] as String,
      variant: (json['variant'] ?? json['storage']) as String?,
      year: ((json['releaseYear'] ?? json['year']) as num?)?.toInt(),
      usd: ((json['fbrValueUsd'] ?? json['usd']) as num).toDouble(),
      pricePkr: (json['pricePkr'] as num?)?.toInt(),
      priceDate: priceDate == null ? null : DateTime.tryParse(priceDate),
      estimate: json['estimate'] as bool? ?? false,
      valueNote: json['valueNote'] as String?,
      featurePhone: json['featurePhone'] as bool? ?? false,
      image: json['image'] as String?,
    );
  }

  final String id;
  final String brand;

  /// Model name without the brand, e.g. `iPhone 16 Pro`, `Galaxy S25 Ultra`.
  final String model;

  /// Memory/storage variant the value applies to (`128GB`, `8/256GB`); null when the value is per model.
  final String? variant;

  /// Launch year.
  final int? year;

  /// Customs value in US$ that FBR/PTA uses for the tax slab.
  final double usd;

  /// Typical Pakistan market price in rupees, when a checked figure exists.
  final int? pricePkr;

  /// When [pricePkr] was checked.
  final DateTime? priceDate;

  /// True when [usd] is our estimate rather than a published FBR value.
  final bool estimate;

  /// Where a published [usd] comes from (e.g. a used-phone valuation ruling).
  final String? valueNote;

  /// Button phone (non-smartphone): lower s.148 income tax in the lowest slab.
  final bool featurePhone;

  /// Optional thumbnail asset; null means the drawn brand-coloured device.
  final String? image;

  /// Storage variant (kept for older callers).
  String? get storage => variant;

  /// `Apple iPhone 16 Pro 128GB`.
  String get displayName => [brand, model, ?variant].join(' ');

  /// `iPhone 16 Pro 128GB`.
  String get shortName => [model, ?variant].join(' ');

  Map<String, dynamic> toJson() => {
    'id': id,
    'brand': brand,
    'model': model,
    'variant': variant,
    'fbrValueUsd': usd,
    'estimate': estimate,
    'pricePkr': pricePkr,
    'priceDate': priceDate == null ? null : _date(priceDate!),
    'releaseYear': year,
    'image': image,
    if (valueNote != null) 'valueNote': valueNote,
    if (featurePhone) 'featurePhone': true,
  };

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is Phone &&
      other.id == id &&
      other.brand == brand &&
      other.model == model &&
      other.variant == variant &&
      other.year == year &&
      other.usd == usd &&
      other.pricePkr == pricePkr &&
      other.priceDate == priceDate &&
      other.estimate == estimate &&
      other.valueNote == valueNote &&
      other.featurePhone == featurePhone &&
      other.image == image;

  @override
  int get hashCode =>
      Object.hash(id, brand, model, variant, year, usd, pricePkr, priceDate, estimate, valueNote, featurePhone, image);

  @override
  String toString() => 'Phone($id, \$$usd${estimate ? ' est.' : ''})';
}
