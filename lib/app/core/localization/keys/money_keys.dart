import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum MoneyKeys implements AppKey {
  buy(ar: 'شراء', en: 'Buy'),
  sell(ar: 'بيع', en: 'Sell'),
  book(ar: 'دفتري', en: 'Book'),
  manual(ar: 'يدوي', en: 'Manual'),
  stale(ar: 'سعر صرف قديم', en: 'Stale exchange rate'),
  rateUnavailable(ar: 'سعر الصرف غير متاح', en: 'Exchange rate unavailable');

  const MoneyKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'money.$name';
}
