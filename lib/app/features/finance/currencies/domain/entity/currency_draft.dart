class CurrencyDraft {
  const CurrencyDraft({
    required this.code,
    required this.name,
    this.symbol,
    this.countryId,
    required this.decimalPlaces,
    required this.roundingIncrement,
    required this.roundingMethod,
    required this.isActive,
  });
  final String code, name, roundingIncrement, roundingMethod;
  final String? symbol;
  final int? countryId;
  final int decimalPlaces;
  final bool isActive;
}
