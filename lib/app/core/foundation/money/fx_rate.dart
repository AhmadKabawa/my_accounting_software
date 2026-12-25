import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

/// Removes display-only trailing zeroes without rounding the stored quote.
String formatFxRate(Object value) =>
    Decimal.tryParse(value.toString().trim())?.toString() ?? value.toString();

enum FxRateSide {
  buy,
  book,
  sell,
  manual;

  static FxRateSide fromCode(String code) =>
      values.firstWhere((side) => side.code == code);

  String get code => name.toUpperCase();
}

/// All quote amounts are units of the selected currency per unit of base.
class FxRateOptions extends Equatable {
  const FxRateOptions({
    required this.defaultSide,
    required this.quotes,
    required this.minimum,
    required this.maximum,
    required this.deviationPercent,
    this.rateId,
  });

  factory FxRateOptions.fromJson(Map<String, dynamic> json) {
    Decimal read(String key) => Decimal.parse(json[key].toString());
    return FxRateOptions(
      defaultSide: FxRateSide.fromCode(json['default_side'] as String),
      quotes: Map.unmodifiable({
        FxRateSide.buy: read('buy_quote'),
        FxRateSide.book: read('book_quote'),
        FxRateSide.sell: read('sell_quote'),
      }),
      minimum: read('min_quote'),
      maximum: read('max_quote'),
      deviationPercent: read('max_deviation_percent'),
      rateId: json['rate_id'] as int?,
    );
  }

  static FxRateOptions? tryFromJson(Map<String, dynamic> json) =>
      json['default_side'] == null ? null : FxRateOptions.fromJson(json);

  final FxRateSide defaultSide;
  final Map<FxRateSide, Decimal> quotes;
  final Decimal minimum, maximum, deviationPercent;
  final int? rateId;

  FxRateSelection approved(FxRateSide side) =>
      FxRateSelection(side, formatFxRate(quotes[side]!));

  FxRateSelection typed(String text, FxRateSide currentSide) {
    final value = Decimal.tryParse(text.trim());
    if (quotes[currentSide] == value && value != null) {
      return FxRateSelection(currentSide, text);
    }
    if (quotes[defaultSide] == value) return FxRateSelection(defaultSide, text);
    for (final entry in quotes.entries) {
      if (entry.value == value) return FxRateSelection(entry.key, text);
    }
    return FxRateSelection(FxRateSide.manual, text);
  }

  bool accepts(FxRateSelection selection, {required bool canManual}) {
    final value = selection.amount;
    if (value == null || value <= Decimal.zero) return false;
    if (selection.side != FxRateSide.manual)
      return quotes[selection.side] == value;
    return canManual &&
        value.scale <= 12 &&
        value >= minimum &&
        value <= maximum;
  }

  @override
  List<Object?> get props => [
    defaultSide,
    quotes,
    minimum,
    maximum,
    deviationPercent,
    rateId,
  ];
}

class FxRateSelection extends Equatable {
  const FxRateSelection(this.side, this.text);
  final FxRateSide side;
  final String text;
  Decimal? get amount => Decimal.tryParse(text.trim());

  bool get isValidManual {
    final value = amount;
    return side == FxRateSide.manual &&
        value != null &&
        value > Decimal.zero &&
        value.scale <= 12;
  }

  @override
  List<Object?> get props => [side, text];
}
