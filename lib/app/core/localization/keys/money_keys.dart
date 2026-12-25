import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum MoneyKeys implements AppKey {
  buy(ar: 'شراء', en: 'Buy'),
  sell(ar: 'بيع', en: 'Sell'),
  book(ar: 'دفتري', en: 'Book'),
  manual(ar: 'يدوي', en: 'Manual'),
  stale(ar: 'سعر صرف قديم', en: 'Stale exchange rate'),
  rateUnavailable(ar: 'سعر الصرف غير متاح', en: 'Exchange rate unavailable'),
  noApprovedRate(
    ar: 'لا يوجد سعر معتمد لهذا التاريخ.',
    en: 'No approved exchange rate for this date.',
  ),
  manualRateWithoutReference(
    ar: 'يمكنك إدخال سعر يدوي. لا يوجد سعر مرجعي لحساب حدود الانحراف.',
    en: 'You can enter a manual rate. No reference is available to calculate limits.',
  ),
  manualRatePositive(
    ar: 'أدخل سعراً أكبر من الصفر بما لا يزيد عن 12 منزلة عشرية.',
    en: 'Enter a positive rate with at most 12 decimal places.',
  ),
  manualRatePermission(
    ar: 'إدخال سعر يدوي يتطلب صلاحية.',
    en: 'Typing a manual rate requires permission.',
  ),
  rateValue(ar: 'سعر الصرف', en: 'Exchange rate'),
  rateWithSide(ar: '{side} {rate}', en: '{side} {rate}'),
  rateEquation(ar: '1 {base} =', en: '1 {base} ='),
  chooseRateSide(ar: 'اختيار جهة سعر الصرف', en: 'Choose exchange-rate side'),
  loadingRate(ar: 'جارٍ تحميل سعر الصرف', en: 'Loading exchange rate'),
  addRate(ar: 'إضافة سعر صرف', en: 'Add exchange rate'),
  manualRateReadOnly(
    ar: 'يمكنك اختيار جهة معتمدة. إدخال رقم يدوي يتطلب صلاحية.',
    en: 'You can choose an approved side. Typing a manual rate requires permission.',
  ),
  optionalRateReason(
    ar: 'سبب السعر اليدوي (اختياري)',
    en: 'Manual rate reason (optional)',
  ),
  manualRateBounds(
    ar: 'المجال المسموح {min} – {max} (±{percent}%)',
    en: 'Allowed range {min}–{max} (±{percent}%)',
  ),
  manualRateInvalid(
    ar: 'أدخل سعراً بين {min} و{max}',
    en: 'Enter a rate between {min} and {max}',
  );

  const MoneyKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'money.$name';
}
