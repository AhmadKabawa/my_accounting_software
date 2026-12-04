import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum CatalogHubKeys implements AppKey {
  groupProductDefinition(ar: 'تعريف المنتج', en: 'Product definition'),
  groupProperties(
    ar: 'الخصائص والمواصفات',
    en: 'Properties and specifications',
  ),
  groupClassification(ar: 'التصنيف الوصفي', en: 'Descriptive classification'),
  title(ar: 'الكتالوج', en: 'Catalog'),
  search(ar: 'بحث في الكتالوج', en: 'Search catalog'),
  searchHint(ar: 'ابحث عن قسم أو وظيفة', en: 'Search catalog areas'),
  noSearchResults(ar: 'لا توجد أقسام مطابقة', en: 'No matching catalog areas'),
  countsSummary(
    ar: '{active} نشطة، {inactive} موقوفة',
    en: '{active} active, {inactive} inactive',
  ),
  subtitle(
    ar: 'نظّم بيانات المنتجات الأساسية من مكان واحد.',
    en: 'Organize your core product data from one place.',
  ),
  brandsDescription(
    ar: 'أدر ماركات المنتجات وشعاراتها وحالتها.',
    en: 'Manage product brands, their logos and status.',
  ),
  productsDescription(
    ar: 'استعرض المنتجات وأدر بياناتها وحالاتها ومتغيراتها.',
    en: 'Browse products and manage their details, status and variants.',
  ),
  colorsDescription(
    ar: 'أدر ألوان المنتجات ورموزها وقيمها المرئية.',
    en: 'Manage product colors, their codes and sample values.',
  ),
  unitsDescription(
    ar: 'إدارة وحدات القياس والرموز وأنواعها.',
    en: 'Manage measurement units, symbols and types.',
  ),
  countriesDescription(
    ar: 'الدول والرموز المستخدمة في بيانات الكتالوج.',
    en: 'Countries and codes used by catalog data.',
  ),
  optionSetsDescription(
    ar: 'إدارة مجموعات الخيارات والقيم المرتبطة بها.',
    en: 'Manage option sets and their values.',
  ),
  attributesDescription(
    ar: 'إدارة خصائص المنتجات وأنواع البيانات والارتباطات.',
    en: 'Manage product attributes, data types and references.',
  ),
  categoriesDescription(
    ar: 'نظّم المنتجات ضمن تصنيفات رئيسية وفرعية واضحة.',
    en: 'Organize products into clear parent categories and subcategories.',
  ),
  gendersDescription(
    ar: 'أدر الأجناس المستخدمة في مجموعات المقاسات.',
    en: 'Manage genders referenced by size groups.',
  ),
  ageGroupsDescription(
    ar: 'أدر الفئات العمرية التي تُستخدم لتصنيف المنتجات.',
    en: 'Manage age groups used to classify products.',
  ),
  sportsDescription(
    ar: 'حدّد الرياضات التي تناسبها منتجاتك مثل كرة القدم والجري.',
    en: 'Define the sports your products suit, such as football and running.',
  ),
  tagsDescription(
    ar: 'أنشئ وسوماً حرة لتصنيف المنتجات والبحث عنها بسرعة.',
    en: 'Create free-form tags to label products and find them quickly.',
  ),
  materialsTitle(ar: 'الخامات', en: 'Materials'),
  fabricTypesTitle(ar: 'أنواع الأقمشة', en: 'Fabric types'),
  materialsDescription(
    ar: 'إدارة الخامات وتركيبات المواد المستخدمة في المنتجات.',
    en: 'Manage materials and compositions used in products.',
  ),
  fabricTypesDescription(
    ar: 'إدارة أنواع الأقمشة وتصنيفاتها وخصائصها.',
    en: 'Manage fabric types, categories and properties.',
  ),
  careInstructionsTitle(ar: 'تعليمات العناية', en: 'Care instructions'),
  careInstructionsDescription(
    ar: 'إدارة إرشادات الغسيل والتجفيف والكيّ والعناية بالمنتجات.',
    en: 'Manage washing, drying, ironing and other product care guidance.',
  ),
  seasonsDescription(
    ar: 'أدر المواسم التي تُستخدم لتصنيف المنتجات وفتراتها.',
    en: 'Manage product seasons and their date ranges.',
  ),
  collectionsDescription(
    ar: 'أدر مجموعات المنتجات وصورها والفترات المرتبطة بها.',
    en: 'Manage product collections, images and date ranges.',
  ),
  open(ar: 'فتح', en: 'Open');

  const CatalogHubKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cataloghub.$name';
}
