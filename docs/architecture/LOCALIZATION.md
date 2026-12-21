# نظام النصوص (Localization)

كل نص ظاهر للمستخدم **كائن واحد** يحمل المفتاح والعربي والإنجليزي، ويُعرَّف كقيمة `enum` داخل `enum` لكل قسم. لا يوجد `AppKeys` ولا أسماء مسطحة.

## الشكل

```dart
// core/localization/translations/app_key.dart
abstract interface class AppKey { String get key; String get ar; String get en; }

// features/auth/presentation/localization/auth_keys.dart
enum AuthKeys implements AppKey {
  signIn(ar: 'تسجيل الدخول', en: 'Sign in');
  const AuthKeys({required this.ar, required this.en});
  @override final String ar;
  @override final String en;
  @override String get key => 'auth.$name';
}

const AppText(AuthKeys.signIn)   // const يعمل، ويُترجم عند تغيير اللغة
```

- `ar` و`en` معاملان `required`: نسيان لغة يكسر البناء.
- المفتاح مشتق من البادئة واسم القيمة؛ لا تُكتب سلسلة المفتاح ولا يتكرر اسم داخل القسم.
- `AppText` و`AppButton` و`Failure` و`AppValidator` تستقبل `AppKey` كما كانت.

## الأقسام وأماكنها

| القسم | المكان |
|---|---|
| `CommonKeys` `FieldKeys` `ValidationKeys` `ErrorKeys` `ServerErrorKeys` `ErpErrorKeys` `ThemeKeys` `NavKeys` `MessageKeys` `BadgeKeys` `ImageKeys` | `core/localization/keys/` |
| `AuthKeys` (بما فيها رسائل نجاح الدخول والتسجيل والخروج والاسترجاع) | `features/auth/presentation/localization/` |
| `ProfileKeys` | `features/profile/presentation/localization/` |
| `OnboardingKeys` | `features/on_boarding/presentation/localization/` |
| `AccessKeys` | `core/access/keys/` (مفاتيح تحميل/فشل الوصول) |

القاعدة: ما يخص ميزة يبقى فيها، والمشترك في `core`. إن تضخم قسم (أكثر من ~60 إدخالاً) يُقسَّم إلى أقسام فرعية (مثل `AuthLoginKeys`)، لأن الـ enum لا يُقسَّم على ملفات.

## إضافة نص أو قسم

1. **نص:** سطر واحد في enum القسم.
2. **قسم/ميزة جديدة:** أنشئ `enum XKeys implements AppKey` في مجلد الميزة، ثم سطر `...XKeys.values` في `lib/app/localization/key_registry.dart`.

## السجل خارج core

`key_registry.dart` (`allKeys`) في جذر التركيب `lib/app/localization/`، لأن وضعه في `core` يجعل `core` يستورد من `features` ويعكس اتجاه الاعتماد. المحمّل `MyDartLoader(allKeys)` في `core` يستقبل القائمة فقط.

## الاختبارات (`test/localization/key_registry_test.dart`)

تفرّد المفاتيح عبر السجل، واكتمال السجل (كل `enum … implements AppKey` مسجَّل)، ونصوص غير فارغة، وتطابق متغيرات `{name}` بين اللغتين، ومنع صيغة `@name`.
وبعد تهيئة `easy_localization` بالمحمّل نفسه `MyDartLoader(allKeys)` لكل لغة (ar وen) يتحقق الاختبار أن `key.tr()` لكل مفتاح مسجَّل يعيد نصاً غير المفتاح نفسه (أي أن السجل يصل فعلاً إلى `tr()`).

## أخطاء القاعدة (ERPnn)

أخطاء الأعمال من القاعدة (`SQLSTATE = ERPnn`، قرار-76) لها قسم `ErpErrorKeys` في `core/localization/keys/`: لكل رمز مفتاح بنصين عربي وإنجليزي، والعربي مأخوذ من `docs/backend/DATA_MODEL.md §5`. المسار: استجابة PostgREST `{code, message, details}` ← `ApiClient` يقرأ `code` فإن كان `ERPnn` أنشأ `ApiException.erp` (نوع `businessRule`) ← `ExceptionMapper` يربطه بـ `ErpErrorKeys.fromCode` ← `FailureTranslator`. نص الخادم والرمز والتفاصيل تُسجَّل للتشخيص ولا تُعرض. رمز غير معروف يعرض النص العام `ErpErrorKeys.unknown`. `ERP33` (`partyVersionConflict`) يترجم تعارض نسخة الطرف/الدور؛ إعادة التحميل والحفظ تبقى مسؤولية تدفق الطرف. عند إضافة رمز في القاعدة أضف مدخلاً هنا؛ اختبار `test/core/error/erp_error_test.dart` يفشل إن اختلفت أكواد الوثيقة عن الـ enum.

الأخطاء ذات المتغيرات (اسم الصنف، النسبة، الرصيد المتاح...) غير مدعومة بعد: تُحسم عند أول شاشة تحتاجها (انظر `docs/OPEN_DECISIONS.md`).

## المتغيرات

صيغة المتغير داخل النص **`{name}` فقط** (صيغة easy_localization)، مثل `{length}` و`{number}`، وتُستبدل عبر `tr(namedArgs: {'name': value})`. صيغة `@name` لا تُستبدل أبداً وتظهر حرفياً للمستخدم؛ يمنعها `test/localization/key_registry_test.dart`. أي نص بمتغير يجب أن يملك اختباراً يتحقق من النص بعد الاستبدال.

## إضافة لغة ثالثة

أضف حقلاً `required` في `AppKey` وفي كل enum (المترجم يرشد إلى المواضع) وحدّث `MyDartLoader`. إن تجاوز العدد 4 لغات يُستبدل الحقل بـ `Map<String,String>`.

## الممنوعات

- نصوص أو أسماء مفاتيح حرة في الشاشات (إلا البيانات الديناميكية).
- بناء `AppKey` من سلسلة في كود الإنتاج (في الاختبارات استخدم `test/helpers/test_key.dart`).
- ملف عربي/إنجليزي منفصل: لا يوجد `app_ar.dart` ولا `app_en.dart`.

## المقايضة

العربية كلها لم تعد في ملف واحد. للمراجعة اللغوية يمكن تصدير `key|ar|en` من `allKeys` إلى CSV بسكربت.


## مفاتيح أضيفت في 2026-11-18

سُجلت في lib/app/localization/key_registry.dart:
- ShellKeys: shell.branch وshell.notificationsUnavailable وshell.userMenu.
- TemplateKeys: template.unsavedChanges وtemplate.save.


## مفاتيح إضافية — 2026-11-19

أضيفت إلى ShellKeys: shell.more. وأضيفت إلى TemplateKeys: template.emptyTitle وtemplate.emptyDescription. جميعها ضمن allKeys عبر key_registry.dart، باللغتين العربية والإنجليزية.


## مفاتيح الشارات — 2026-11-19

أُضيف BadgeKeys إلى core/localization/keys/badge_keys.dart وسُجل في lib/app/localization/key_registry.dart. يشمل النصوص العربية والإنجليزية لحالات المستند والسداد، والحالة الاحتياطية المحايدة، ونصاً طويلاً لاختبارات الالتفاف. كل نص ظاهر في AppBadge وDocStatusBadge يمر عبر AppKey.


## مفاتيح Catalog UI — 2026-11-19

أضيف enum `CatalogUiKeys` في `core/localization/keys/catalog_ui_keys.dart` وسُجّل ضمن `allKeys` في `key_registry.dart`. يشمل البحث والاختيار والمرشحات ومسحها وتطبيقها، حالات الفراغ والتحميل، وأزرار الترقيم والفرز، باللغتين العربية والإنجليزية.


## تحديث مفاتيح Catalog UI — 2026-11-19

أضيفت مفاتيح CatalogUiKeys التالية إلى enum المسجّل مسبقاً ضمن allKeys:
- activeFilterLabel بقيمتي {label} و{value} لعرض اسم المرشح وقيمته عبر tr(namedArgs: …)، مع تطابق المتغيرات بين العربية والإنجليزية.
- removeFilter لوصف إجراء إزالة شارة المرشح.
- sortBy لفتح خيارات فرز الجدول على الهاتف.
- paginationLabel لعرض الصفحة الحالية وآخر صفحة ضمن مفتاح واحد مع {page} و{lastPage}.


## تعديل مفاتيح Catalog UI — إصلاحات المراجعة 2026-11-19

أضيف `CatalogUiKeys.clearSelection` (زر مسح اختيار SearchableDropdown). وحُذفت مفاتيح لم يستعملها أي كود أو اختبار: `page` و`of` و`selectAll` و`selected` و`cancel` و`loading` و`sortAscending` و`sortDescending`؛ ترقيم الصفحات يستعمل `paginationLabel` وحده. أعد إضافة أي منها عند وجود شاشة تستهلكه فعلاً.


## مفاتيح لوحة التحكم AUTH-04 — 2026-11-20

أُبقي `HomeKeys` في قسم home وسُجّلت قيمه مسبقاً ضمن `allKeys` في `key_registry.dart`. أصبحت مفاتيحه `dashboardTitle` و`noAvailableCardsTitle` و`noAvailableCardsDescription`؛ لكل منها نص عربي وإنجليزي. استُخدمت مفاتيح الحالة الفارغة في AUTH-04، ولا توجد نصوص واجهة ثابتة خارج AppKey.

## إضافة مفاتيح فرز CRUD — 2026-11-22

أضيف CatalogUiKeys.removeSort لوصف إزالة معيار فرز مستقل عن إزالة شارة الفلتر. بقي تسجيل CatalogUiKeys.values عبر key_registry.dart.

أضيف CatalogUiKeys.moveSortUp وCatalogUiKeys.moveSortDown لتوضيح تغيير أولوية معيار الفرز في أدوات إعادة الترتيب.


## مفاتيح الصور — 2026-11-24

أضيف `ImageKeys` في `core/localization/keys/image_keys.dart` وسُجّل ضمن `allKeys` في `lib/app/localization/key_registry.dart`. يحتوي `unsupportedType` و`tooLarge` و`readFailed` و`dropHint` بالعربية والإنجليزية؛ تستخدمها أدوات Core المشتركة بدلاً من رسائل ثابتة أو مفاتيح خاصة بميزة واحدة.


## مفاتيح قوالب الطباعة

تُعرّف أسماء القوالب المدمجة في core/localization/keys/print_template_keys.dart كـ PrintTemplateKeys، وتُسجّل قيم enum في lib/app/localization/key_registry.dart خارج core. يخزن القالب المفتاح النصي لا نصاً مترجماً ثابتاً؛ تعرضه طبقة الواجهة بترجمة المفتاح. لا يستورد Core سجل المفاتيح أو أي Feature.
