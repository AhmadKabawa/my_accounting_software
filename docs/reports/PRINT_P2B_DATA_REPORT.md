# PRINT P2B DATA — تقرير التنفيذ

## الحالة

**غير مكتملة — لا تدمج هذا الفرع بوصفه تسليم P2B نهائياً.**

الفرع: `feat/print-p2b-data`  
طلب المراجعة: [#239](https://github.com/AhmadKabawa/my_accounting_software/pull/239) (Draft)  
قاعدة العمل: `vscode` عند `4703855b542b4c190436010c58d0652fcb17e9ca`.

## ما نُفّذ

- أضيف `PrintFieldDefinition.required` بافتراضي `false`.
- أضيف `PrintMoneyValue.approximate` بافتراضي `false`، ويضيف `format()` بادئة `≈ ` عند التحويل التقريبي.
- أضيف `PrintRecord.copies` بافتراضي 1.
- عُدّل `PrintComposer` ليحسب النسخ لكل سجل مضروبة في `PrintCompositionOptions.copies`، ويرفض النسخ غير الصالحة والإجمالي فوق `LabelLimits.maxTotal`، ويكرر السجلات متتالية. مشاكل الحقول تحمل فهرس سجل الإدخال الأصلي.
- وُثّقت الدلالات في ADR وخريطة Core.

## قرارات تحفظية

- مقارنة P1 مع `vscode` أظهرت أن `feat/print-foundation-p1` موجود بالفعل في تاريخ `vscode` (لا توجد commits فريدة لدمجها)، لذلك لم يُجرَ دمج ثانٍ.
- لم تُضف أي تغييرات إلى قاعدة البيانات أو migrations أو مفاتيح سرية.
- لا يمكن اعتماد أي حقل على أنه مطلوب تلقائياً؛ سجل المنتج المستقبلي يجب أن يعلن صراحةً أن `barcode` و`price` مطلوبان.
- لم أُجرِ أي تعديل على ملفات المنفّذ A المحمية.

## ما لم يُنفّذ

- `StoredPrintTemplate` و`PrintTemplateRemoteMeta` ونتيجة الحفظ المختومة.
- توسيع cache/repository ببيانات meta و`isStale/remoteFailed` ودعم `includeInactive` والحفظ وحماية القوالب المدمجة في مسار الحفظ.
- مصدر Dio لجدول `print_templates` وRPC `save_print_template` وتحويل الصفوف وحقن DI.
- ميزة `features/print_templates/`.
- صلاحية `print.templates.manage` ومفاتيح ERP31/ERP32 وترجمات ar/en.
- ميزة بيانات المنتج: RPC client، الدفعات، النماذج/parser، سجل الحقول، builder، loader، DI.
- اختبارات الوحدات والـ fixtures واختبارات حدود الاستيراد المطلوبة.
- تحديث اختبارات المُركّب الحالية لتغطية النسخ والحقول الاختيارية وعلامة التقريب.

## التحقق وCI

- لا تتوفر بيئة Flutter محلية في جلسة التنفيذ؛ لم يُشغّل `dart format` أو `flutter analyze` أو `flutter test` محلياً.
- مرجع P1: CI run [#12045](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/49968479331) ناجح على `ce1df9377044c61028f1f1f86e8819d430837d5f`.
- على `vscode`: run [#12265](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50184517871) ناجح؛ run [#12266](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50197150476) كان قيد الانتظار عند بدء العمل.
- محاولة CI على أول commit للفرع (#12271) أُلغيت، ولا توجد نتيجة CI مؤكدة على رأس الفرع الحالي. الحالة: **NOT_VERIFIED**.
- لم يتم التحقق من الاتصال الحي بـ Supabase أو الصلاحيات الفعلية أو أسعار فعلية.
- لا يوجد دمج إلى `vscode`.

## commits

- `ee91a15187c8231680f39cb9d958eb72c0d091fc` — الحقول الاختيارية وبيانات التقريب.
- `31b0b7edf9aba9c660f8fd7f25d8c5dc1743a966` — نسخ السجل والتركيب.
- `8d274fb2022307e1b8ab9144d2b0adcb57c6ec52` — توثيق ADR.
- `dc42adc281c724c99be6e5f41fbb8e8d63e11993` — خريطة Core.

رأس الفرع وقت إعداد التقرير: `dc42adc281c724c99be6e5f41fbb8e8d63e11993`.
