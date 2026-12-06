# مكوّنات اختيار الكيانات

## أي مكوّن لأي حاجة

| الحاجة | المكوّن المعتمد | ملاحظة |
|---|---|---|
| حقل اختيار كيان من الكتالوج (مفرد أو متعدد) | `LookupPickerField` فوق `AppEntityPicker` | الاستخدام الافتراضي في كل مكان |
| إضافة عدة عناصر إلى جدول | `AppEntityPicker` بوضع trigger | يعيد `List<T>` ثم الجدول يحمل الإلزامي والترتيب |
| قائمة قصيرة ثابتة (حالة أو نوع أو enum) | `AppChipSelect` أو `AppDropdownMenu` | ليست كياناً من الكتالوج |
| اختيار كيان بدون إضافة سريعة أو فلاتر | `AppEntityPicker` بلا `quickAdd` ولا `filters` | لا تستخدم المنتقيات القديمة |
| `AppLookupPicker` وأغلفته | قديم (LEGACY) | عام على كيان `T`، يبقى لمستهلكيه الحاليين |
| منتقيات وفلتر الاقتطاعات القديمة | قديم (LEGACY) | مرشحة للحذف بعد التعميم |
| `SearchableDropdown` | قديم للكتالوجات | يبقى في تبويب نوع المنتج حتى نقله إلى وضع trigger |
| `AppQuickCreateDialog` | خارج مسار الإضافة السريعة الموحدة | لا يُستخدم في كود جديد |

## كيف أضيف حقل اختيار جديد

1. أضف spec في ملف الإعدادات المركزي.
2. استخدم `LookupPickerField(spec: LookupFieldSpecs.<name>, ...)`.
3. عرّف الكتالوج وقدراته في `CatalogLookupKind`.
4. استخدم `LookupFilterPresets` و`LookupSortPresets` دون نسخ الفلاتر.
5. أضف الإضافة السريعة عبر `ProductDetailsQuickAdd.quickAdd` فقط.

## أنواع الكتالوج الـ15

| النوع | مقسّم من الخادم | فلتر الرمز | ترتيب الاسم | ترتيب الرمز | فلتر مستوى | التنفيذ |
|---|---|---|---|---|---|---|
| `productTypes` | لا | نعم | نعم | نعم | لا | محلي |
| `brands` | نعم | نعم (`slug`) | نعم | نعم (`slug`) | لا | خادم |
| `countries` | لا | نعم | نعم | نعم | لا | محلي |
| `categories` | نعم | نعم (`slug`) | نعم | نعم (`slug`) | نعم | خادم |
| `genders` | لا | نعم | نعم | نعم | لا | محلي |
| `colors` | لا | نعم | نعم | نعم | لا | محلي |
| `units` | لا | لا (`symbol` لا يعد عمود رمز) | نعم | لا | لا | محلي |
| `ageGroups` | لا | لا | نعم | لا | لا | محلي |
| `seasons` | لا | نعم | نعم | نعم | لا | محلي |
| `collections` | لا | نعم | نعم | نعم | لا | محلي |
| `sports` | لا | نعم | نعم | نعم | لا | محلي |
| `tags` | لا | لا (`slug` لا يُعرض كرمز) | نعم | لا | لا | محلي |
| `materials` | لا | نعم | نعم | نعم | لا | محلي |
| `fabricTypes` | لا | نعم | نعم | نعم | لا | محلي |
| `careInstructions` | لا | نعم | نعم | نعم | لا | محلي |

يُقسّم نوع جديد من الخادم تقريباً فوق 300 صف، ويُضبط بقيمة `isServerPaged` وقدراته في `CatalogLookupKind`.

الترتيب من الخادم يتبع collation قاعدة البيانات وقد يختلف عن الترتيب المحلي للعربية والأحرف الكبيرة والصغيرة.

## ما يُغيّر مركزياً

- الشكل والثوابت: `app_entity_picker/` + tokens داخل Core.
- الفلاتر والترتيبات: `LookupFilterPresets` و`LookupSortPresets`.
- الإضافة السريعة: `ProductDetailsQuickAdd.quickAdd` و`QuickCreateKind`.
- النصوص: مفاتيح الترجمة في `catalog_ui_keys.dart` و`basic_keys.dart`.

## قائمة مرشحة للحذف بعد التعميم

شرط الحذف أن يكون عدد المستهلكين صفراً:

- `LookupSinglePicker`
- `LookupMultiPicker`
- `LookupFilterBar`
- `CategorySelectionPicker`
- عقود `pickers/di`
- `app_lookup_picker/`
- `AppQuickCreateDialog`
- `SearchableDropdown`
- `AppChipSelect`
- `ProductColorQuickAddCoordinator`
