import 'package:accounting_software/app/core/localization/translations/app_key.dart';

/// Messages of the brand domain failures.
enum BrandFailureKeys implements AppKey {
  brandUsageUnknown(
    ar: 'تعذر التحقق من ارتباط المنتجات بهذه العلامة',
    en: 'Could not verify whether products are linked to this brand.',
  ),
  brandInUse(
    ar: 'لا يمكن حذف الماركة لأنها مرتبطة بمنتجات أو قواعد خصم. يمكنك إيقافها بدلاً من ذلك.',
    en: 'This brand is referenced by products or discount rules. Deactivate it instead.',
  ),
  nameRequired(
    ar: 'أدخل اسم الماركة.',
    en: 'Enter a brand name.',
  ),
  slugInvalid(
    ar: 'الكود اختياري، ويجب أن يحتوي على أحرف إنجليزية صغيرة وأرقام وشرطات فقط.',
    en: 'The optional code must use lowercase English letters, numbers and hyphens only.',
  ),
  brandAlreadyExists(
    ar: 'اسم الماركة أو كودها مستخدم مسبقاً. اختر قيمة مختلفة.',
    en: 'The brand name or code is already in use. Choose a different value.',
  ),
  inactiveDuplicate(
    ar: 'توجد ماركة مطابقة لكنها غير فعّالة. فعّلها من صفحة الماركات بدلاً من إنشاء نسخة جديدة.',
    en: 'A matching brand exists but is inactive. Reactivate it in Brands instead of creating another.',
  );

  const BrandFailureKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'brandfailures.$name';
}
