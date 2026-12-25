import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';

class ExchangeRateModel {
  const ExchangeRateModel({
    required this.id,
    required this.fromCurrencyId,
    required this.toCurrencyId,
    required this.rate,
    required this.buyQuote,
    required this.sellQuote,
    required this.bookQuote,
    required this.rateDate,
    required this.source,
    this.note,
    required this.isApproved,
    this.createdBy,
    this.createdAt,
  });
  final int id, fromCurrencyId, toCurrencyId;
  final String rate, buyQuote, sellQuote, bookQuote, source;
  final DateTime rateDate;
  final String? note, createdBy;
  final bool isApproved;
  final DateTime? createdAt;

  factory ExchangeRateModel.fromJson(Map<String, dynamic> j) {
    int parseId(String k) {
      final v = j[k];
      final n = v is int ? v : int.tryParse('$v');
      if (n == null) throw FormatException('Invalid $k');
      return n;
    }

    final date = DateTime.tryParse('${j['rate_date']}');
    if (date == null) throw const FormatException('Invalid rate date');
    final legacy = j['rate'].toString();
    return ExchangeRateModel(
      id: parseId('id'),
      fromCurrencyId: parseId('from_currency_id'),
      toCurrencyId: parseId('to_currency_id'),
      rate: legacy,
      buyQuote: (j['buy_quote'] ?? legacy).toString(),
      sellQuote: (j['sell_quote'] ?? legacy).toString(),
      bookQuote: (j['book_quote'] ?? legacy).toString(),
      rateDate: date,
      source: j['source'] as String,
      note: j['note'] as String?,
      isApproved: j['is_approved'] as bool? ?? false,
      createdBy: j['created_by']?.toString(),
      createdAt: DateTime.tryParse('${j['created_at'] ?? ''}'),
    );
  }

  ExchangeRate toEntity() => ExchangeRate(
    id: id,
    fromCurrencyId: fromCurrencyId,
    toCurrencyId: toCurrencyId,
    rate: rate,
    buyQuote: buyQuote,
    sellQuote: sellQuote,
    bookQuote: bookQuote,
    rateDate: rateDate,
    source: source,
    note: note,
    isApproved: isApproved,
    createdBy: createdBy,
    createdAt: createdAt,
  );
}
