import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum BanksFailureKeys implements AppKey {
  duplicate(
    ar: 'الرمز البنكي أو رقم الحساب مستخدم بالفعل في نطاقه.',
    en: 'The bank code or account number is already used in its scope.',
  ),
  immutableSource(
    ar: 'لا يمكن تغيير البنك أو الفرع أو عملة الحساب بعد إنشائه.',
    en: 'The bank, branch and currency cannot change after creation.',
  );

  const BanksFailureKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'banks.failure.$name';
}

