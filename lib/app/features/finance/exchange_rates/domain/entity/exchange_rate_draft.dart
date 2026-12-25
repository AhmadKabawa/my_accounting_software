class ExchangeRateDraft {
  const ExchangeRateDraft({
    required this.fromCurrencyId,
    required this.toCurrencyId,
    required this.rate,
    String? buyQuote,
    String? sellQuote,
    String? bookQuote,
    required this.rateDate,
    required this.source,
    this.note,
    required this.isApproved,
  }) : buyQuote = buyQuote ?? rate,
       sellQuote = sellQuote ?? rate,
       bookQuote = bookQuote ?? rate;

  final int fromCurrencyId, toCurrencyId;
  /// Legacy rate mirrors bookQuote and is retained for old consumers.
  final String rate, buyQuote, sellQuote, bookQuote, rateDate, source;
  final String? note;
  final bool isApproved;
}
