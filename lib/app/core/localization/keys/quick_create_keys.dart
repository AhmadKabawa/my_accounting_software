import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum QuickCreateDialogKeys implements AppKey {
  title(ar: 'إضافة عنصر', en: 'Add item'),
  brandTitle(ar: 'إضافة ماركة', en: 'Add brand'),
  brandName(ar: 'اسم الماركة', en: 'Brand name'),
  productTypeTitle(ar: 'إضافة نوع منتج', en: 'Add product type'),
  name(ar: 'الاسم', en: 'Name'),
  code(ar: 'الكود', en: 'Code'),
  codeOptional(
    ar: 'كود اختياري (أحرف إنجليزية صغيرة وأرقام وشرطات)',
    en: 'Optional code (lowercase English letters, numbers and hyphens)',
  ),
  save(ar: 'حفظ', en: 'Save'),
  cancel(ar: 'إلغاء', en: 'Cancel'),
  nameRequired(ar: 'أدخل الاسم', en: 'Enter a name'),
  nameTooLong(
    ar: 'يجب ألا يتجاوز الاسم 150 حرفاً.',
    en: 'Name must be 150 characters or fewer.',
  );

  const QuickCreateDialogKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'quickcreatedialog.${toString().split('.').last}';
}
