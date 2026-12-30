import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PortalKeys implements AppKey {
  title(ar: 'البيع الذكي', en: 'Sales portal'),
  catalog(ar: 'الكتالوج', en: 'Catalog'),
  product(ar: 'تفاصيل المنتج', en: 'Product details'),
  search(ar: 'اسم المنتج أو رمزه أو الباركود', en: 'Product name, SKU or barcode'),
  filter(ar: 'تصفية المنتجات', en: 'Filter products'),
  apply(ar: 'تطبيق الفلاتر', en: 'Apply filters'),
  category(ar: 'التصنيف', en: 'Category'),
  brand(ar: 'الماركة', en: 'Brand'),
  color(ar: 'اللون', en: 'Color'),
  size(ar: 'المقاس', en: 'Size'),
  gender(ar: 'الجنس', en: 'Gender'),
  age(ar: 'الفئة العمرية', en: 'Age group'),
  sport(ar: 'الرياضة', en: 'Sport'),
  season(ar: 'الموسم', en: 'Season'),
  minPrice(ar: 'أقل سعر', en: 'Minimum price'),
  maxPrice(ar: 'أعلى سعر', en: 'Maximum price'),
  rangeError(ar: 'الحد الأعلى أقل من الحد الأدنى', en: 'Maximum is below minimum'),
  onlyAvailable(ar: 'المتوفر فقط', en: 'In stock only'),
  sortByName(ar: 'الاسم', en: 'Name'),
  toPrice(ar: 'إلى', en: 'to'),
  priceAsc(ar: 'الأقل سعراً', en: 'Lowest price'),
  priceDesc(ar: 'الأعلى سعراً', en: 'Highest price'),
  newest(ar: 'الأحدث', en: 'Newest'),
  found(ar: 'المنتجات المطابقة', en: 'Matching products'),
  available(ar: 'متوفر', en: 'In stock'),
  low(ar: 'قليل', en: 'Low stock'),
  out(ar: 'غير متوفر', en: 'Out of stock'),
  quantity(ar: 'المتوفر {count}', en: 'Available {count}'),
  other(ar: 'الفروع الأخرى', en: 'Other branches'),
  scan(ar: 'مسح الباركود', en: 'Scan barcode'),
  scanAgain(ar: 'لم نجد الصنف. امسح رمزاً آخر أو ابحث بالاسم.', en: 'No match. Scan another barcode or search by name.'),
  empty(ar: 'لا منتجات منشورة', en: 'No published products'),
  emptyHint(ar: 'تحقق من الفرع المختار.', en: 'Check the selected branch.'),
  noResults(ar: 'لا منتجات مطابقة', en: 'No matching products'),
  resetHint(ar: 'غيّر معايير البحث أو امسح الفلاتر.', en: 'Change your search or clear the filters.'),
  unavailable(ar: 'خدمة البيع غير متاحة حالياً لهذا الفرع.', en: 'Sales service is currently unavailable for this branch.'),
  missing(ar: 'تعذر العثور على المنتج', en: 'Product not found'),
  description(ar: 'الوصف', en: 'Description'),
  materials(ar: 'الخامات والنسب', en: 'Material composition'),
  fabrics(ar: 'أنواع الأقمشة', en: 'Fabric types'),
  primary(ar: 'أساسي', en: 'Primary'),
  care(ar: 'تعليمات العناية', en: 'Care instructions'),
  model(ar: 'رمز الموديل', en: 'Model code'),
  image(ar: 'صورة {index} من {count}', en: 'Image {index} of {count}'),
  choose(ar: 'اختر اللون والمقاس', en: 'Choose a color and size'),
  add(ar: 'إضافة للسلة', en: 'Add to cart');

  const PortalKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'salesPortal.$name';
}
