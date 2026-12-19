import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum FinancialAccountsFailureKeys implements AppKey {
  duplicate(
    ar: 'هذا المصدر مرتبط بحساب مالي آخر.',
    en: 'This source is already linked to a financial account.',
  ),
  changedSource(
    ar: 'المصدر غير فعّال أو تغيرت عملته أو فرعه؛ أعد اختيار المصدر.',
    en: 'The source is inactive or its currency or branch changed; select it again.',
  ),
  invalidGl(
    ar: 'اختر حساب دليل فعالاً وقابلاً للترحيل (ERP09).',
    en: 'Select an active, postable GL account (ERP09).',
  );
  const FinancialAccountsFailureKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'finance.financialAccounts.failure.$name';
}

