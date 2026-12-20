# تقرير تنفيذ `fix/ui-core-foundation`

- **المستودع:** `AhmadKabawa/my_accounting_software`
- **الفرع الأساسي:** `vscode`
- **Commit الأساس عند الإنشاء:** `aeda84119feda286640ec0d3cba1a3b3b39d7fdb`
- **فرع التنفيذ:** `fix/ui-core-foundation`
- **حدود الملفات:** `lib/app/core` واختباراته، مع تقرير التسليم في `docs/archive/reports`. أُجري تعديل Feature واحد محدود في `ColorAppearanceSection` لمزامنة منتقي الألوان مع متحكم HEX عند مسح/استرجاع الحقول؛ لا تغييرات في منطق الأعمال أو البيانات.
- **الاعتماديات/قاعدة البيانات:** لا حزم جديدة، لا migrations، لا تغييرات Supabase.

## 1. ما نُفّذ

### A1 — الرسائل وعمليات التراجع
- استُبدل عرض الرسائل العادية من `SnackBar` بمضيف Overlay واحد لكل root Overlay، مع قائمة رسائل مستقلة.
- نجاح/تحذير/معلومة تنتهي بعد 3 ثوانٍ، والخطأ يبقى حتى الإغلاق. يوجد زر إغلاق لكل رسالة.
- موضع العرض أعلى الشاشة داخل SafeArea؛ الهاتف بعرض المساحة المتاحة، والتابلت/الديسكتوب بعرض token `toastWidth` (400/420 على التابلت/الديسكتوب).
- منع التكرار يعتمد على النوع والنص ومعاملات الترجمة و`dedupeKey` الاختياري؛ لذلك يمكن إظهار النص نفسه لسجلين مختلفين.
- أصبح `actionKey` و`onAction` قابلين للاستخدام فعلياً، وأضيف `messageArgs` للرسائل.
- أضيفت رسالة تراجع لتفعيل/إيقاف الحالة: تنفيذ الإجراء العكسي عند ضغط «تراجع». كما أضيف التراجع لمسح/استرجاع حقول النموذج.
- في `CrudFlowsConfig`، الرسالة الفردية تستخدم `{'name': itemLabel(item)}` إذا كانت `messageArgs` غائبة أو فارغة. الحذف الجماعي وتعطيل الحالة الجماعي يمرران `count`؛ هذا السلوك كان موجوداً في `CrudBulkActions` وتم الإبقاء عليه.

### A2 — AppFormDialog وSlugGenerator
- أضيف X في الترويسة على الهاتف والديسكتوب.
- أضيف زرا مسح الحقول واسترجاع القيم الأصلية، ظاهران دائماً ويتعطلان عند عدم وجود تغييرات أو عدم انطباق الوضع. ينفذان فوراً ويعرضان رسالة مع إجراء «تراجع». أضيفت مزامنة listener في `ColorAppearanceSection` كي يتحدث `AppColorPicker` عند تغيير متحكم HEX من خارج المنتقي.
- أزيل زر إعادة الضبط من الفوتر؛ بقي الفوتر بترتيب إلغاء outlined ثم حفظ primary.
- حفظ التعديل معطّل عندما لا توجد تغييرات.
- أضيفت فواصل رفيعة بين الترويسة والمحتوى والفوتر، وحشوة عمودية sm للمحتوى.
- أضيف طلب تركيز تلقائي لأول عنصر قابل للتركيز داخل النموذج في وضع الإضافة.
- تأكيد مغادرة النموذج أصبح بعنوان «تجاهل التغييرات؟»، والاختياران «متابعة التعديل» و«تجاهل التغييرات».
- أضيف `SlugGenerator.generate`: تحويل صوتي عربي داخلي، تطبيع إنجليزي، وصيغة slug ASCII؛ عند عدم وجود أحرف صالحة يستخدم `item-<suffix>` قصيراً. أضيف اختبار عربي/إنجليزي/نص بلا أحرف صالحة.

### A3 — الحذف
- عنوان تأكيد الحذف أصبح سؤالاً مع اسم العنصر عبر `CommonKeys.deleteItemQuestion` و`titleArgs: {'name': targetName}`.
- بقي إجراء الحذف ظاهراً ومعطلاً عند `canDelete == false` افتراضياً؛ وأضيف `deleteDisabledReasonKey` لعرض سبب أسفل الإجراء المعطل.
- وُسم `hideDeleteWhenCannotDelete` بـ deprecated مع الإبقاء عليه للتوافق، وقيمته الافتراضية false.
- تقرير العمليات الجماعية الحالي يعرض عدد الناجح/المتعذر وأسباب العناصر المتعذرة من `BulkResultDialog`؛ لم يُستبدل عقد `BulkResult`.

### A4 — مكونات Core
- أضيف `AppStatusBadge` للحالتين نشط/موقوف اعتماداً على `AppBadge` ونغماته.
- أضيف `CrudCard` و`CrudCardInfo`: صورة اختيارية، عنوان، سطر ثانوي، شرائح معلومات، حالة، وقائمة إجراءات. العنوان/الوصف محدودان على الهاتف.
- أضيف `StatusFilterDropdown` مبنياً على `SearchableDropdown` مع خيارات الكل/نشط/موقوف و`clearable: false`.
- أضيف `AppDateFormatter` و`AppDateText` بتوقيت سوريا الثابت UTC+3، دون حزمة منطقة زمنية.
- أضيف `ValueOrDash` لتوحيد القيم الفارغة.
- في `CrudDataSection`، إذا تطابق مفتاح وصف الحالة الفارغة مع مفتاح العنوان، يستخدم وصف Catalog الافتراضي بدلاً منه.
- زر الفرز مخفي أصلاً في `FilterBar` عندما تكون `sortOptions` فارغة؛ لم أكرر هذا السلوك.

### A5 — وضع العرض
- أصبح التخزين بمفتاح `screenId + deviceClass` (mobile/tablet/desktop)، مع fallback إلى المفتاح القديم للحفاظ على التفضيلات السابقة.
- `CrudListScreen` يمرر فئة الجهاز عند إنشاء `ViewModeCubit`.
- أزيل خيار الجدول من مبدّل العرض على الهاتف، كما يفرض `AppDataView` البطاقات على الهاتف حتى لو كانت هناك قيمة قديمة محفوظة للجدول. ويحوّل `ViewModeCubit` قيمة `table` القديمة أو أي اختيار جدول على الهاتف إلى `cards` حتى تتطابق حالة المبدّل مع العرض الفعلي.

### A6 — AppIcons
- عُدّلت الأيقونات المطلوبة: brands، ageGroups، genders، attributes/filter، copy، restore، block، visibility/add/close/logout/check.
- أضيفت أيقونات مميزة لـ sizeSystems وcareInstructions وseasons وcollections وcountries وfabricTypes وmaterials، إضافة إلى deleteSweep وrestartAlt.
- أضيف token `toastWidth` (360/400/420) وأُبقي `snackBarWidth` كاسم deprecated للتوافق.
- لم أجد استدعاءات لـ `AppIcons.receivable` أو `AppIcons.payable` في شجرة الفرع التي راجعتها؛ لذلك لم أضف wrapper انعكاس غير مستخدم. لم يُنفّذ اختبار بصري RTL لهذين الرمزين.

### A7 — الاختبارات المضافة/المعدلة
- SlugGenerator: عربي، إنجليزي، fallback، وصحة النمط.
- Toast: تكرار النص لسجلين مختلفين، تنفيذ undo، استمرار الخطأ، انتهاء النجاح بعد 3 ثوانٍ، وموضع RTL.
- AppFormDialog: X، تعطيل حفظ التعديل غير المتغير، مسح/استرجاع فوري مع undo، وتحديث اختبارات تأكيد المغادرة.
- AppDateFormatter: اختبار UTC+3 الثابت، مع اختبارات AppDateText للتاريخ والوقت والتاريخ فقط والقيم الفارغة.
- CrudCard: اختبار العناصر الأساسية؛ AppStatusBadge: التمييز بين نغمتي النشط والموقوف.
- StatusFilterDropdown: اختيار الحالة والتحقق من منع المسح nullable؛ ValueOrDash: تقليم النصوص الفارغة.
- ViewModeCubit: استعادة تفضيل الشاشة، الفصل حسب الجهاز، وتحويل الجدول إلى بطاقات على الهاتف.
- Color editor: اختبار regression لمسح HEX وتحديث واجهة AppColorPicker.
- Route guards: مقارنة جرد المسارات المسجلة شاملاً مسارات التفاصيل الديناميكية.

## 2. ما لم يُنفّذ + السبب

1. **حقل slug داخل قسم «خيارات متقدمة» القابل للطي:** أضيف مولّد Core، لكن لم أضف حقل نموذج عام أو أعدل شاشات Features. إدراج الحقل وتوصيله باسم المنتج/العلامة يتطلب تعديل builders المملوكة للميزات، وهو خارج نطاق السماح بتعديل Features في هذه المهمة. يجب على B/C/D استخدام `SlugGenerator.generate` وإضافة الحقل الاختياري عند اعتماد النموذج.
2. **الظل عند تمرير محتوى AppFormDialog:** لم أضف ظل scroll تفاعلياً؛ يتطلب مراقبة ScrollController وحالات التمرير واختبارها على الهاتف والديسكتوب.
3. **توحيد الفواصل lg بين الأقسام وmd بين الحقول:** ترتيب الأقسام والحقول داخل `widget.child` مملوك للـ Feature builder؛ لم أفرض تخطيطاً على محتوى لا يعرف Core حدوده الدلالية.
4. **تراجع القيم الخارجية غير النصية في CrudEditorDialog:** undo المشترك يستعيد Controllers التابعة لـ `CrudEditorFields`. مزامنة منتقي الألوان مع متحكم HEX عولجت في `ColorAppearanceSection`؛ أما أي حالة Feature خارج هذه الحقول وغير مشتقة منها، فيجب على مالكها توفير undo موازٍ.
5. **اعتماد المكونات الجديدة في شاشات Features:** لم أعمم استعمال `AppStatusBadge` و`CrudCard` و`StatusFilterDropdown` و`AppDateText` و`ValueOrDash` على شاشات Features؛ تبقى هذه خطوة اعتماد لاحقة لكل شاشة مستهلكة. التعديل الوحيد خارج Core هو إصلاح مزامنة منتقي الألوان المذكور أعلاه.
6. **تغطية المكونات الجديدة:** أضيفت اختبارات widget لـ `AppStatusBadge` و`StatusFilterDropdown` و`AppDateText` و`ValueOrDash`، إضافة إلى اختبار fallback الخاص بـ `ViewModeCubit` واختبار regression لمسح منتقي الألوان.
7. **التحقق المرئي عبر Chrome/Windows/الهاتف:** غير متاح في بيئة هذه المهمة، ولم أدّعِ تنفيذه.

## 3. القرارات الافتراضية المطبّقة
- عرض Toast على الهاتف بعرض المساحة المتاحة داخل SafeArea، وعلى التابلت/الديسكتوب بعرض token ثابت 400/420.
- مهلة 3 ثوانٍ لكل أنواع Toast عدا الخطأ الذي يبقى حتى الإغلاق.
- هوية التكرار: النوع + النص المترجم + معاملات الترجمة + `dedupeKey`؛ من دون `dedupeKey` تبقى الرسائل المتطابقة تماماً مكررة واحدة.
- `CrudFlowsConfig.messageArgs` الفارغة تستبدل بـ `name` الافتراضي.
- تفضيلات العرض القديمة تُقرأ كـ fallback فقط إلى أن يختار المستخدم وضعاً مستقلاً لفئة الجهاز.
- الهاتف لا يعرض الجدول حتى لو كان اختياراً محفوظاً سابقاً؛ ويعرض `cards` في الحالة المحفوظة وفي مبدّل العرض.

## 4. API الجديدة/المعدّلة — مرجع B وC وD

```dart
MessageViewWidgets.showMessage(
  context,
  messageKey: key,
  messageArgs: {'name': label},
  dedupeKey: recordId,
  actionKey: CommonKeys.undo,
  onAction: undoCallback,
);

AppFormDialog(
  // ...
  isEditing: true,
  onClearAll: () => undoCallback,
  onRestoreOriginal: () => undoCallback,
);

CrudEditorFields.snapshot();
CrudEditorFields.clearAll();
CrudEditorFields.restoreSnapshot(snapshot);

SlugGenerator.generate(name);

AppStatusBadge(
  isActive: item.isActive,
  activeLabel: FeatureKeys.active,
  inactiveLabel: FeatureKeys.inactive,
);

CrudCard(
  title: item.name,
  subtitle: item.code,
  image: optionalImage,
  info: [CrudCardInfo(label: FeatureKeys.code, value: item.code)],
  status: statusWidget,
  actions: rowActions,
);

StatusFilterDropdown(
  value: selectedStatus,
  onChanged: updateStatus,
  labelKey: FeatureKeys.status,
  allStatusesKey: FeatureKeys.allStatuses,
  activeKey: FeatureKeys.active,
  inactiveKey: FeatureKeys.inactive,
);

AppDateFormatter.format(date, localizations: MaterialLocalizations.of(context));
AppDateFormatter.formatDate(date, localizations: MaterialLocalizations.of(context));
AppDateText(value: date, dateOnly: true);
ValueOrDash(value: nullableValue);

AppSettingsManager.setViewMode(
  screenId,
  mode.name,
  deviceClass: 'mobile', // mobile | tablet | desktop
);
AppSettingsManager.getViewMode(
  screenId,
  deviceClass: 'desktop',
);

showConfirmDialog(
  context,
  titleKey: CommonKeys.deleteItemQuestion,
  titleArgs: {'name': targetName},
  // ...
);

CrudFlowsConfig(
  // ...
  deleteDisabledReasonKey: FeatureKeys.deleteDisabledReason,
);
```

تواقيع إضافية:
- `AppRowAction.disabledReasonKey`: مفتاح يشرح سبب تعطيل الإجراء.
- `AppMenuEntry.description`: نص ثانوي يظهر تحت عنوان عنصر القائمة.
- `ViewModeCubit(deviceClass: ...)`: يحفظ وضع العرض حسب فئة الجهاز.
- `AppComponentSize.toastWidth`: token عرض Toast، و`snackBarWidth` deprecated.

## 5. طلبات تغيير لجهات أخرى
- **B/C/D:** عند بناء نماذج slug، استوردوا `SlugGenerator` واجعلوا slug اختيارياً داخل قسم متقدم، مع توليد عند الفراغ. يلزم أيضاً اعتماد مكونات الحالة والبطاقات ومرشح الحالة عند انطباقها.
- **مالكو الشاشات:** مرروا `deleteDisabledReasonKey` عندما يكون سبب منع الحذف معروفاً، و`dedupeKey` (معرف السجل) عند عرض رسائل متطابقة لسجلات مختلفة.
- لم أطلب تغييراً في قاعدة البيانات أو migrations. اقتصر تعديل Feature على مزامنة واجهة منتقي الألوان مع متحكم الحقل.

## 6. الفحوصات
- **لم يُشغَّل محلياً:** `dart format`، `flutter analyze`، `flutter test`، تشغيل التطبيق، أو اختبارات Supabase؛ لا تتوفر بيئة Flutter/Supabase في هذه المهمة.
- **CI على نسخة الإصلاح:** تشغيل GitHub Actions رقم `3068` على `merge/ui-core-foundation-mobile-mode` نجح في `dart format` و`flutter analyze` وجميع الاختبارات (**1698 اختباراً ناجحاً**). لا يعني ذلك تشغيل الاختبارات محلياً؛ التحقق النهائي للفرع المسلّم يتم أيضاً عبر PR checks بعد تحديث `fix/ui-core-foundation`.
