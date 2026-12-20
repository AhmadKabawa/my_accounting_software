import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum CashboxesFailureKeys implements AppKey {
  duplicate(
    ar: 'رمز الصندوق أو العملة مستخدم مسبقاً؛ أعد تفعيل السجل إن كان معطلاً.',
    en: 'The cashbox code or currency already exists; reactivate it if inactive.',
  ),
  immutableBranch(
    ar: 'لا يمكن نقل صندوق قائم إلى فرع آخر.',
    en: 'An existing cashbox cannot be moved to another branch.',
  );

  const CashboxesFailureKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cashboxes.failure.$name';
}

