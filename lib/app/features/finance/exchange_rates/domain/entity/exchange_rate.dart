class ExchangeRate {
  const ExchangeRate({
    required this.id,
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
    this.createdBy,
    this.createdAt,
  }) : buyQuote = buyQuote ?? rate,
       sellQuote = sellQuote ?? rate,
       bookQuote = bookQuote ?? rate;

  final int id, fromCurrencyId, toCurrencyId;
  /// Legacy rate remains the book quote for backwards compatibility.
  final String rate, buyQuote, sellQuote, bookQuote, source;
  final DateTime rateDate;
  final String? note, createdBy;
  final bool isApproved;
  final DateTime? createdAt;
}
