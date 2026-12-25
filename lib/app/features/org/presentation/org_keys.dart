import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum OrgKeys implements AppKey {
  title(ar: 'الفروع والمستودعات', en: 'Branches & warehouses'),
  overviewGroup(ar: 'الهيكل التنظيمي', en: 'Organization structure'),
  currenciesGroup(ar: 'العملات وأسعار الصرف', en: 'Currencies and exchange rates'),
  overviewSubtitle(ar: 'إدارة الفروع والمستودعات والبيانات التنظيمية.', en: 'Manage branches, warehouses and organization settings.'),
  overviewSearch(ar: 'بحث في المؤسسة', en: 'Search organization'),
  overviewSearchHint(ar: 'ابحث عن قسم أو وظيفة', en: 'Search organization areas'),
  overviewNoResults(ar: 'لا توجد أقسام مطابقة', en: 'No matching organization areas'),
  branchesDescription(ar: 'إدارة الفروع والمستودعات ونطاقاتها التشغيلية.', en: 'Manage branches, warehouses and their operational scopes.'),
  currenciesDescription(ar: 'إدارة العملات الأساسية وإعدادات عرض المبالغ.', en: 'Manage currencies and monetary display settings.'),
  exchangeRatesDescription(ar: 'متابعة أسعار الصرف واعتماد الأسعار التاريخية.', en: 'Review exchange rates and historical rate approvals.'),
  branches(ar: 'الفروع', en: 'Branches'),
  warehouses(ar: 'المستودعات', en: 'Warehouses'),
  addBranch(ar: 'فرع جديد', en: 'New branch'),
  addWarehouse(ar: 'مستودع جديد', en: 'New warehouse'),
  editBranch(ar: 'تعديل الفرع', en: 'Edit branch'),
  editWarehouse(ar: 'تعديل المستودع', en: 'Edit warehouse'),
  edit(ar: 'تعديل', en: 'Edit'),
  details(ar: 'التفاصيل', en: 'Details'),
  home(ar: 'الرئيسية', en: 'Home'),
  back(ar: 'إلى الفروع', en: 'Back to branches'),
  code(ar: 'الرمز', en: 'Code'),
  name(ar: 'الاسم', en: 'Name'),
  address(ar: 'العنوان', en: 'Address'),
  phone(ar: 'الهاتف', en: 'Phone'),
  type(ar: 'النوع', en: 'Type'),
  branch(ar: 'الفرع', en: 'Branch'),
  general(ar: 'عام', en: 'General'),
  shopFloor(ar: 'صالة', en: 'Shop floor'),
  central(ar: 'مركزي', en: 'Central'),
  returns(ar: 'مرتجعات', en: 'Returns'),
  damaged(ar: 'تالف', en: 'Damaged'),
  sellable(ar: 'قابل للبيع', en: 'Sellable'),
  sellableHint(
    ar: 'عند تعطيله لا يمكن بيع الأصناف من هذا المستودع.',
    en: 'When disabled, items in this warehouse cannot be sold.',
  ),
  notSellable(ar: 'غير قابل للبيع', en: 'Not sellable'),
  online(ar: 'تجهيز طلبات أونلاين', en: 'Online fulfillment'),
  onlineHint(
    ar: 'فعّله إذا كان هذا المستودع يجهّز طلبات المتجر الإلكتروني.',
    en: 'Enable when this warehouse fulfills online store orders.',
  ),
  active(ar: 'فعّال', en: 'Active'),
  inactive(ar: 'معطّل', en: 'Inactive'),
  all(ar: 'الكل', en: 'All'),
  activate(ar: 'تفعيل', en: 'Activate'),
  deactivate(ar: 'تعطيل', en: 'Deactivate'),
  search(ar: 'ابحث بالرمز أو الاسم', en: 'Search by code or name'),
  clearSearch(ar: 'مسح البحث', en: 'Clear search'),
  sortName(ar: 'حسب الاسم', en: 'By name'),
  sortCode(ar: 'حسب الرمز', en: 'By code'),
  ascending(ar: 'تصاعدي', en: 'Ascending'),
  descending(ar: 'تنازلي', en: 'Descending'),
  previous(ar: 'السابق', en: 'Previous'),
  next(ar: 'التالي', en: 'Next'),
  rowsPerPage(ar: 'عدد الصفوف', en: 'Rows per page'),
  emptyBranches(ar: 'لا توجد فروع', en: 'No branches'),
  emptyWarehouses(ar: 'لا توجد مستودعات', en: 'No warehouses'),
  showWarehouses(ar: 'عرض المستودعات', en: 'Show warehouses'),
  hideWarehouses(ar: 'طي المستودعات', en: 'Hide warehouses'),
  readOnly(ar: 'قراءة فقط', en: 'Read only'),
  createDamagedTitle(ar: 'إعداد مستودع تالف', en: 'Set up DAMAGED warehouse'),
  createDamagedMessage(
    ar: 'تم إنشاء الفرع. هل تريد إعداد مستودع تالف له الآن؟',
    en: 'The branch was created. Set up its DAMAGED warehouse now?',
  ),
  lastDamaged(
    ar:
        'قد يكون هذا آخر مستودع تالف فعّال للفرع. '
        'سيؤدي غيابه إلى فشل استلام تحويل فيه تالف.',
    en:
        'This may be the last active damaged warehouse in the branch. '
        'Without one, receiving damaged transfer quantities will fail.',
  ),
  confirmChange(
    ar: 'هل تريد تغيير حالة التفعيل؟',
    en: 'Change the active status?',
  ),
  centralWarehouse(
    ar: 'مستودعات مركزية بلا فرع',
    en: 'Central warehouses without a branch',
  ),
  codeLocked(
    ar: 'رمز الفرع ثابت بعد إنشائه لأنه يدخل في ترقيم المستندات.',
    en: 'The branch code is fixed because it is used in document numbering.',
  ),
  retry(ar: 'إعادة المحاولة', en: 'Retry'),
  error(ar: 'تعذر تنفيذ العملية', en: 'Could not complete the operation'),
  required(ar: 'هذا الحقل مطلوب', en: 'This field is required'),
  invalidLength(ar: 'طول النص غير صالح', en: 'Invalid text length'),
  branchOverview(ar: 'بيانات الفرع', en: 'Branch overview'),
  warehouseUsage(ar: 'استخدام المستودع', en: 'Warehouse usage'),
  status(ar: 'الحالة', en: 'Status'),
  statusSaved(ar: 'تم تحديث الحالة', en: 'Status updated'),
  noResults(ar: 'لا توجد نتائج مطابقة', en: 'No matching results'),
  clearFiltersHint(
    ar: 'عدّل الفلاتر أو عبارة البحث.',
    en: 'Adjust the filters or search terms.',
  ),
  branchesHint(
    ar: 'تظهر هنا الفروع التي يمكنك الوصول إليها.',
    en: 'Branches you can access appear here.',
  ),
  warehousesHint(
    ar: 'تظهر هنا المستودعات ضمن هذا النطاق.',
    en: 'Warehouses within this scope appear here.',
  ),
  later(ar: 'لاحقاً', en: 'Later'),
  damagedHint(
    ar: 'يمكنك إعداد مستودع تالف لاستلام التحويلات التي تتضمن تالفاً.',
    en: 'Set up a DAMAGED warehouse to receive damaged quantities in transfers.',
  ),
  countsUnavailable(ar: 'العدّ غير متاح', en: 'Count unavailable'),
  currenciesTitle(ar: 'العملات', en: 'Currencies'),
  exchangeRatesTitle(ar: 'أسعار الصرف', en: 'Exchange rates');

  const OrgKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  // The enum has a member called name, so use the instance representation.
  String get key => 'org.${toString().split('.').last}';
}
