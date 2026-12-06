import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductSizesKeys implements AppKey {
  addGroup(ar: 'إضافة مجموعة مركزية', en: 'Add central group'),
  statusFilter(ar: 'الحالة', en: 'Status'),
  active(ar: 'فعال', en: 'Active'),
  inactive(ar: 'غير فعال', en: 'Inactive'),
  sortName(ar: 'الاسم', en: 'Name'),
  sortCode(ar: 'الرمز', en: 'Code'),
  codeFilter(ar: 'توفر الرمز', en: 'Code availability'),
  withCode(ar: 'له رمز', en: 'With code'),
  withoutCode(ar: 'بلا رمز', en: 'Without code'),
  noGroupsAvailableTitle(
    ar: 'لا توجد مجموعات مقاسات متاحة',
    en: 'No size groups available',
  ),
  noGroupsAvailableDescription(
    ar: 'أنشئ مجموعة مقاسات من الإدارة المركزية ثم ارجع إلى المنتج لاختيارها.',
    en: 'Create a size group in central management, then return here to select it.',
  ),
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
  ),
  suggestionChangesTitle(
    ar: 'تغيّرت اقتراحات المقاسات',
    en: 'Size suggestions changed',
  ),
  suggestionChangesDescription(
    ar: 'تغيّر النوع أو الجنس. راجع المقاسات الحالية والاقتراحات، ثم اختر الإضافات التي تريدها. لن يُحذف أو يُستبدل أي مقاس.',
    en: 'The product type or genders changed. Review current sizes and suggestions, then choose additions. No existing size will be removed or replaced.',
  ),
  currentSelection(ar: 'المحدد حالياً', en: 'Currently selected'),
  proposedSelection(ar: 'اقتراحات للإضافة', en: 'Suggested additions'),
  noCurrentSelection(
    ar: 'لا توجد مجموعات أو مقاسات محددة.',
    en: 'No groups or sizes selected.',
  ),
  applySuggestedAdditions(ar: 'إضافة المحدد', en: 'Add selected'),
  dismissSuggestedChanges(ar: 'ليس الآن', en: 'Not now');

  const ProductSizesKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.sizes.$name';
}
