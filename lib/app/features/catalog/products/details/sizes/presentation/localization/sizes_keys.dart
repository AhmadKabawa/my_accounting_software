import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductSizesKeys implements AppKey {
  selectionTitle(
    ar: 'مجموعات ومقاسات المنتج',
    en: 'Product size groups and sizes',
  ),
  selectionDescription(
    ar: 'اختر مجموعات المقاسات والمقاسات المتاحة للمنتج. يمكن حفظ المنتج دون تحديد مقاسات.',
    en: 'Choose the size groups and sizes available to this product. A product may be saved without sizes.',
  ),
  noSizesSelected(
    ar: 'لم تُضف مقاسات بعد. يمكنك حفظ المنتج دون مقاسات.',
    en: 'No sizes selected yet. The product can be saved without sizes.',
  ),
  loadFailed(
    ar: 'تعذر تحميل بيانات المقاسات.',
    en: 'Could not load size data.',
  ),
  retry(ar: 'إعادة المحاولة', en: 'Retry'),
  manageCentralSizes(ar: 'إدارة المقاسات المركزية', en: 'Manage central sizes'),
  unavailableTitle(
    ar: 'المقاسات غير متاحة الآن',
    en: 'Sizes are not available yet',
  ),
  unavailableDescription(
    ar: 'يتطلب اختيار المقاسات وجود مسودة محفوظة للمنتج أولاً.',
    en: 'A saved product draft is required before selecting sizes.',
  ),
  forbidden(
    ar: 'ليست لديك صلاحية قراءة بيانات المقاسات.',
    en: 'You are not allowed to read size data.',
  ),
  usedSize(
    ar: 'لا يمكن إزالة هذا المقاس لأنه مستخدم في متغير.',
    en: 'This size cannot be removed because it is used by a variant.',
  ),
  usedGroup(
    ar: 'لا يمكن إزالة هذه المجموعة لاحتوائها على مقاس مستخدم.',
    en: 'This group cannot be removed because it contains a size used by a variant.',
  );

  const ProductSizesKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.sizes.$name';
}
