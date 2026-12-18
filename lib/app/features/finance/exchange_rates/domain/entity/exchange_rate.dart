class ExchangeRate {
  const ExchangeRate({
    required this.id,
    required this.fromCurrencyId,
    required this.toCurrencyId,
    required this.rate,
    required this.rateDate,
    required this.source,
    this.note,
    required this.isApproved,
    this.createdBy,
    this.createdAt,
  });
  final int id, fromCurrencyId, toCurrencyId;
  final String rate, source;
  final DateTime rateDate;
  final String? note, createdBy;
  final bool isApproved;
  final DateTime? createdAt;
}
