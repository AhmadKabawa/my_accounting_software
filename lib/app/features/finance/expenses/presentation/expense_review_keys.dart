import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ExpenseReviewKeys implements AppKey {
  title(ar: 'مراجعة مصروفات الكاشير', en: 'Cashier expense review'),
  description(
    ar: 'مراجعة المصروفات المرحّلة من صندوق الكاشير',
    en: 'Review posted cashier expenses',
  ),
  cashier(ar: 'الكاشير', en: 'Cashier'),
  session(ar: 'بداية الجلسة', en: 'Session opened'),
  reviewer(ar: 'المراجِع', en: 'Reviewer'),
  reviewedAt(ar: 'وقت المراجعة', en: 'Reviewed at'),
  reviewed(ar: 'مراجَع', en: 'Reviewed'),
  pending(ar: 'غير مراجَع', en: 'Unreviewed'),
  mark(ar: 'تمت المراجعة', en: 'Mark reviewed'),
  note(ar: 'ملاحظة المراجعة (اختياري)', en: 'Review note (optional)'),
  empty(ar: 'لا توجد مصروفات للمراجعة', en: 'No expenses to review'),
  emptyDescription(
    ar: 'لا توجد مصروفات ضمن حالة المراجعة المختارة.',
    en: 'No expenses in the selected review state.',
  );

  const ExpenseReviewKeys({required this.ar, required this.en});
  @override
  final String ar, en;
  @override
  String get key => 'expenseReview.$name';
}
