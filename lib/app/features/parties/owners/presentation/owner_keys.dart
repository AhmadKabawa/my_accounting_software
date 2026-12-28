import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum OwnerKeys implements AppKey {
  title(ar: 'الملاك والشركاء', en: 'Owners and partners'),
  description(ar: 'إدارة أدوار الملكية ونسب الشركاء.', en: 'Manage ownership roles and partner shares.'),
  create(ar: 'مالك جديد', en: 'New owner'),
  percentage(ar: 'نسبة الملكية (%)', en: 'Ownership share (%)'),
  percentageHelp(ar: 'اختيارية، من 0 إلى 100، حتى أربع منازل عشرية.', en: 'Optional; 0–100, up to four decimal places.'),
  totalShare(ar: 'مجموع نسب الفعّالين (%)', en: 'Active ownership shares (%)'),
  shareUnavailable(ar: 'مجموع النسب غير متاح حتى يوفر الخادم إجمالياً موثوقاً.', en: 'Total ownership shares are unavailable until the server provides an authoritative aggregate.'),
  search(ar: 'بحث بالاسم أو الهاتف', en: 'Search name or phone'),
  empty(ar: 'لا يوجد ملاك', en: 'No owners'),
  duplicate(ar: 'هذا الطرف مالك بالفعل.', en: 'This party is already an owner.'),
  pending(ar: 'تعذّر تأكيد الحفظ. أعد فتح السجل قبل أي محاولة أخرى.', en: 'Save could not be verified. Reopen the record before trying again.'),
  unavailable(ar: 'غير متاح', en: 'Unavailable'),
  history(ar: 'حركات المالك', en: 'Owner transactions'),
  emptyHistory(ar: 'لا توجد حركات مقروءة', en: 'No visible transactions'),
  date(ar: 'التاريخ', en: 'Date'),
  reason(ar: 'السبب', en: 'Reason'),
  account(ar: 'الحساب المالي', en: 'Financial account'),
  amount(ar: 'المبلغ', en: 'Amount'),
  withdrawal(ar: 'سحب مالك', en: 'Owner withdrawal'),
  contribution(ar: 'مساهمة مالك', en: 'Owner contribution'),
  draft(ar: 'مسودة', en: 'Draft'),
  posted(ar: 'مرحّل', en: 'Posted'),
  reversed(ar: 'معكوس', en: 'Reversed'),
  cancelled(ar: 'ملغى', en: 'Cancelled');
  const OwnerKeys({required this.ar, required this.en});
  @override
  final String ar, en;
  @override
  String get key => 'owners.$name';
}
