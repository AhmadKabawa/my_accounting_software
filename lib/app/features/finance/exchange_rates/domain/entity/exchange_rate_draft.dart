class ExchangeRateDraft {
  const ExchangeRateDraft({
    required this.fromCurrencyId,
    required this.toCurrencyId,
    required this.rate,
    required this.rateDate,
    required this.source,
    this.note,
    required this.isApproved,
  });
  final int fromCurrencyId, toCurrencyId;
  final String rate, rateDate, source;
  final String? note;
  final bool isApproved;
}
