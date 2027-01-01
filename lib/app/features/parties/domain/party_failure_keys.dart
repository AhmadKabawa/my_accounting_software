import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PartyFailureKeys implements AppKey {
  codeTaken(ar: 'استُخدم الرمز. اختر اقتراحاً جديداً أو أدخل رمزاً آخر.',
    en: 'Code already used. Request a suggestion or enter another code.'),
  duplicate(ar: 'الرمز أو دور الطرف مستخدم مسبقاً',
    en: 'The code or party role already exists'),
  saveUncertain(ar: 'نتيجة الحفظ غير مؤكدة. أغلق النموذج وراجع السجل قبل إعادة المحاولة.',
    en: 'Save outcome is uncertain. Close the editor and review the record before retrying.'),
  savedReloadFailed(ar: 'تم الحفظ ولكن تعذرت إعادة القراءة. أغلق النموذج وحدّث القائمة.',
    en: 'Saved, but reload failed. Close the editor and refresh the list.'),
  partialSave(ar: 'حُفظ جزء من التعديل. راجع البيانات المعادة قبل المحاولة.',
    en: 'Part of the change was saved. Review reloaded data before retrying.'),
  partialAddress(ar: 'ربما تغير العنوان الافتراضي. راجع العناوين قبل المحاولة.',
    en: 'The default address may have changed. Review addresses before retrying.'),
  existingRole(ar: 'الطرف يحمل هذا الدور مسبقاً',
    en: 'The party already has this role');
  const PartyFailureKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'parties.failure.$name';
}
