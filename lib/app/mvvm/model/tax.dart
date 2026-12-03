/// Tax calculator models (spec §5.6). Amounts are whole rupees; rates are
/// fractions (0.18 = 18%). The maths lives in `TaxCalculator`.
library;

/// Which DIRBS registration route the tax is worked out for.
enum TaxMode {
  /// Passport, within 60 days of arrival: no customs duty, no income tax.
  passport('Passport'),

  /// CNIC, on the Active Taxpayers List.
  cnicFiler('CNIC filer'),

  /// CNIC, not on the Active Taxpayers List: income tax doubled (provisional).
  cnicNonFiler('CNIC non-filer');

  const TaxMode(this.label);

  final String label;

  bool get isCnic => this != TaxMode.passport;
}

/// One value slab from `assets/data/tax_slabs.json`.
///
/// A slab covers values above [minUsdExclusive] and up to [maxUsdInclusive]
/// ("exceeding X and up to Y"). The top slab has no upper bound.
class TaxSlab {
  const TaxSlab({
    required this.minUsdExclusive,
    required this.maxUsdInclusive,
    required this.regulatoryDuty,
    required this.salesTaxRate,
    required this.customsDutyRate,
    required this.incomeTax,
    required this.incomeTaxFeaturePhone,
    required this.levy,
    this.levyProvisional = false,
  });

  factory TaxSlab.fromJson(Map<String, dynamic> json) {
    final incomeTax = (json['incomeTax'] as num).toInt();
    return TaxSlab(
      minUsdExclusive: (json['minUsdExclusive'] as num? ?? 0).toDouble(),
      maxUsdInclusive: (json['maxUsdInclusive'] as num?)?.toDouble(),
      regulatoryDuty: (json['regulatoryDuty'] as num).toInt(),
      salesTaxRate: (json['salesTaxRate'] as num).toDouble(),
      customsDutyRate: (json['customsDutyRate'] as num).toDouble(),
      incomeTax: incomeTax,
      incomeTaxFeaturePhone: (json['incomeTaxFeaturePhone'] as num?)?.toInt() ?? incomeTax,
      levy: (json['levy'] as num).toInt(),
      levyProvisional: json['levyProvisional'] as bool? ?? false,
    );
  }

  final double minUsdExclusive;

  /// Null for the top slab.
  final double? maxUsdInclusive;

  /// Fixed regulatory duty (Rs), both registration routes.
  final int regulatoryDuty;

  /// Sales tax as a fraction of (value + duties).
  final double salesTaxRate;

  /// Additional customs duty as a fraction of the customs value (CNIC only).
  final double customsDutyRate;

  /// s.148 advance income tax for a smartphone (Rs, CNIC filer).
  final int incomeTax;

  /// s.148 income tax for a feature phone (Rs). Equals [incomeTax] except in the lowest slab.
  final int incomeTaxFeaturePhone;

  /// Mobile handset levy (Rs), both registration routes.
  final int levy;

  /// True when sources disagree on [levy] (the US$100–200 slab).
  final bool levyProvisional;

  bool contains(double usd) => usd > minUsdExclusive && (maxUsdInclusive == null || usd <= maxUsdInclusive!);

  /// `Up to $30`, `$100–200`, `Above $700`.
  String get label {
    final max = maxUsdInclusive;
    if (max == null) return 'Above \$${_usd(minUsdExclusive)}';
    if (minUsdExclusive <= 0) return 'Up to \$${_usd(max)}';
    return '\$${_usd(minUsdExclusive)}–${_usd(max)}';
  }

  static String _usd(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

  Map<String, dynamic> toJson() => {
    'minUsdExclusive': minUsdExclusive,
    'maxUsdInclusive': maxUsdInclusive,
    'regulatoryDuty': regulatoryDuty,
    'salesTaxRate': salesTaxRate,
    'customsDutyRate': customsDutyRate,
    'incomeTax': incomeTax,
    'incomeTaxFeaturePhone': incomeTaxFeaturePhone,
    'levy': levy,
    'levyProvisional': levyProvisional,
  };

  @override
  bool operator ==(Object other) =>
      other is TaxSlab &&
      other.minUsdExclusive == minUsdExclusive &&
      other.maxUsdInclusive == maxUsdInclusive &&
      other.regulatoryDuty == regulatoryDuty &&
      other.salesTaxRate == salesTaxRate &&
      other.customsDutyRate == customsDutyRate &&
      other.incomeTax == incomeTax &&
      other.incomeTaxFeaturePhone == incomeTaxFeaturePhone &&
      other.levy == levy &&
      other.levyProvisional == levyProvisional;

  @override
  int get hashCode => Object.hash(
    minUsdExclusive,
    maxUsdInclusive,
    regulatoryDuty,
    salesTaxRate,
    customsDutyRate,
    incomeTax,
    incomeTaxFeaturePhone,
    levy,
    levyProvisional,
  );

  @override
  String toString() => 'TaxSlab($label)';
}

/// One row of the breakdown. [amountPkr] is rounded to whole rupees for display.
class TaxLine {
  const TaxLine(this.label, this.amountPkr, {this.provisional = false});

  static const regulatoryDuty = 'Regulatory duty';
  static const customsDuty = 'Customs duty';
  static const salesTax = 'Sales tax';
  static const incomeTax = 'Income tax';
  static const levy = 'Mobile levy';

  final String label;
  final int amountPkr;

  /// Sources disagree on this figure; show it with a "provisional" mark.
  final bool provisional;

  @override
  bool operator ==(Object other) =>
      other is TaxLine && other.label == label && other.amountPkr == amountPkr && other.provisional == provisional;

  @override
  int get hashCode => Object.hash(label, amountPkr, provisional);

  @override
  String toString() => 'TaxLine($label, $amountPkr${provisional ? ', provisional' : ''})';
}

/// The result of one calculation.
///
/// [lines] are in display order: Regulatory duty, Customs duty (CNIC only),
/// Sales tax, Income tax (CNIC only), Mobile levy. Each line is rounded on its
/// own; [total] is the unrounded sum rounded once, so it can differ from the
/// sum of [lines] by a rupee.
class TaxBreakdown {
  const TaxBreakdown({
    required this.mode,
    required this.usd,
    required this.rate,
    required this.customsValuePkr,
    required this.slab,
    required this.lines,
    required this.total,
  });

  final TaxMode mode;

  /// FBR customs value in US$.
  final double usd;

  /// PKR per US$ used for the conversion.
  final double rate;

  /// [usd] × [rate], rounded to whole rupees.
  final int customsValuePkr;

  final TaxSlab slab;
  final List<TaxLine> lines;
  final int total;

  /// True when any line rests on a figure sources disagree on.
  bool get provisional => lines.any((l) => l.provisional);

  @override
  String toString() => 'TaxBreakdown(${mode.label}, \$$usd @ $rate, ${slab.label}, total $total, $lines)';
}
