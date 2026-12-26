import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum RevaluationKeys implements AppKey {
  search(
    ar: 'ابحث باسم الفترة أو رقمها',
    en: 'Search fiscal period name or ID',
  ),
  endDate(ar: 'نهاية الفترة', en: 'Period end'),
  status(ar: 'الحالة', en: 'Status'),
  account(ar: 'الحساب', en: 'Account'),
  party(ar: 'الطرف', en: 'Party'),
  noPeriods(ar: 'لا توجد فترات مطابقة', en: 'No matching fiscal periods'),

  title(ar: 'إعادة تقييم العملات', en: 'FX revaluation'),
  description(
    ar: 'تقييم أرصدة نهاية الفترة وترحيل فروق الصرف',
    en: 'Value period-end balances and post FX adjustments',
  ),
  period(ar: 'الفترة المالية', en: 'Fiscal period'),
  selectPeriod(
    ar: 'اختر فترة مالية لعرض مسودة إعادة التقييم.',
    en: 'Choose a fiscal period to review its revaluation.',
  ),
  noDraft(ar: 'لا توجد مسودة لهذه الفترة.', en: 'This period has no draft.'),
  draft(ar: 'مسودة إعادة التقييم', en: 'Revaluation draft'),
  posted(ar: 'إعادة تقييم مرحّلة', en: 'Posted revaluation'),
  reversed(ar: 'إعادة تقييم معكوسة', en: 'Reversed revaluation'),
  draftAction(ar: 'احسب المسودة', en: 'Calculate draft'),
  postAction(ar: 'رحّل إعادة التقييم', en: 'Post revaluation'),
  reverseAction(ar: 'اعكس أول الفترة التالية', en: 'Reverse on opening day'),
  confirmPost(
    ar: 'سيُرحّل فرق الصرف بتاريخ إقفال الفترة.',
    en: 'Post the FX adjustment on the period closing date.',
  ),
  confirmReverse(
    ar: 'سيُعكس القيد في أول يوم من الفترة التالية.',
    en: 'Reverse the journal on the first day of the following period.',
  ),
  native(ar: 'الرصيد بالعملة الأصلية', en: 'Native balance'),
  carrying(ar: 'الرصيد الدفتري بالأساس', en: 'Base carrying balance'),
  adjustment(ar: 'التعديل بالأساس', en: 'Base adjustment'),
  noPositions(
    ar: 'لا توجد أرصدة أجنبية في هذه الفترة.',
    en: 'There are no foreign balances for this period.',
  ),
  selectBranch(
    ar: 'اختر فرعاً من الشريط العلوي',
    en: 'Select a branch in the top bar',
  );

  const RevaluationKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'revaluation.$name';
}
