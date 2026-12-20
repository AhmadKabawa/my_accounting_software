# تقرير P4 — حالة التنفيذ والتحقق

## الملخص التنفيذي

هذا الفرع يحتوي إصلاحات وتحسينات قابلة للتحقق في محرك الطباعة وتبويب الطباعة، لكنه **لا ينجز نطاق P4 الكامل** الوارد في طلب التنفيذ. تبقى إدارة القوالب ومحررها واستيراد/تصدير JSON ودعم الصور وإعدادات الطباعة المعاد هيكلتها غير منفذة. لذلك يبقى PR #260 مسودة ولا يُدمج على أنه P4 مكتمل.

- فرع العمل: `feat/print-p4-1-settings-images-templates` (موجود مسبقاً ومبني على `integration/v2-intake-print-picker-combined`).
- PR المسودة: [#260](https://github.com/AhmadKabawa/my_accounting_software/pull/260) إلى `vscode`؛ مفتوح وغير مدمج.
- آخر تشغيل CI موثق وناجح: [50521957621](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50521957621) على `a9a6a4523dd9ca647eae7b078e01334b53320f36`.
- فحص رأس الفرع الحالي قبل هذا التحديث (`1a7bb1c66e3fec615395adf422e75ee016e76f82`) لم يُرجع أي workflow run أو status check؛ لذلك **لا يوجد دليل CI أخضر على رأس الفرع الحالي**. لا تُنقل نتيجة SHA القديم إلى الكود الأحدث.

## ما أُنجز في هذه الجولة

### إصلاح السعر

- أزيل رسم المستطيل الأسود والنص الأبيض المفروض على كل `PrintMoneyValue` في `PrintTemplateRenderer`.
- أصبح السعر يُرسم كنص أسود على خلفية بيضاء مثل بقية النصوص.
- أضيف اختبار انحدار يتحقق من تباين منطقة السعر.
- **قيد توثيقي:** لم أستخرج في هذه الجولة السلوك التاريخي من ملفات `raster_label_renderer.dart` و`html_label_encoder.dart` المحذوفة؛ لذلك لا أدّعي أن قرار الشكل يطابق كل تفاصيل الملصق القديم. يجب استكمال المقارنة التاريخية قبل اعتماد هذا القرار نهائياً، خصوصاً لقالبَي 50×30 و70×50.

### الرسم وإعادة استخدام التخطيط

- تُزال مشاكل الرسم المكررة بمفتاح `sourceRecordIndex + elementIndex + reason` عند بناء المستند النهائي.
- يُعاد استخدام المحتوى المجهّز لنفس كائن `ComposedRecord` بين النسخ المتكررة بدلاً من إعادة إنشاء TextPainters والباركود لكل نسخة. يُعاد ضبط حالة إسقاط النص قبل رسم كل نسخة لأن قرار الإسقاط خاص بالخلية.
- يبقى RGBA متاحاً لمسار ESC/POS.
- صار ترميز PNG اختيارياً: لا يُنشأ عند طلب الرسم من دون PNG، ويُحتفظ به لمسار PDF/المعاينة. استُخدم `includeRaster` للتحكم بإنشاء PNG، لا بحذف RGBA.
- أضيفت اختبارات لتكرار مشكلة الباركود عبر ثلاث نسخ، وللتأكد من وجود RGBA وعدم توفر PNG عند عدم طلبه.
- أُصلح اختيار PNG في `PrintDocumentService`: PDF يطلب PNG، وESC/POS لا يطلبه. كشف CI الأول بعد تغيير هذا العقد أن مسار PDF كان يطلب صفحة بلا PNG؛ عُكس الشرط وأُعيد تشغيل CI بنجاح.

### تبويب الطباعة

- أضيف ملخص الجاهزية وإجراء «طباعة الجاهز فقط».
- يعاد تركيب المستند من المتغيرات الجاهزة فقط، مع المحافظة على عدد النسخ، ثم يمر عبر خدمة الطباعة وفحوصات التخطيط المعتادة.
- أضيف اختبار دفعة مختلطة للتحقق من عدم إرسال المتغير الذي لديه مشكلة تركيب مع السماح بطباعة الجاهز.

### إصلاحات مساعدة ظهرت أثناء CI

- قُسمت بعض ملفات حوارات العملات وأسعار الصرف وملفات مساعدة القوائم لتجاوز حد طول الملف.
- عُدّل اختبار اتساق `CatalogLookup` ليطابق التعبير بعد تطبيع المسافات.
- عولجت ملاحظات التحليل الخاصة بأجزاء حالة الحوارات.

## حالة مراحل P4 حسب الطلب الأصلي

| المرحلة | الحالة |
|---|---|
| 0 — إعدادات/انحرافات P3 | **مكتمل برمجياً باستثناء المقارنة التاريخية للسعر**: PrinterSettingsCubit يدير اكتشاف الأجهزة وتحميل إعدادات الدور وتغيير الدور والحفظ والاستعادة وتصنيف الفشل؛ PrinterSettingsStore.read يعيد null فقط عند غياب البيانات ويمرر أخطاء التخزين/البيانات التالفة. توجد اختبارات فشل القراءة/الكتابة/reset، وتغير الجهاز الذي يبطل المنفذ المحفوظ، وWeb Serial. شاشة الإعدادات تحتفظ بـ StatefulWidget لحالة حقول النموذج المحلية، لكن عمليات التحميل والحفظ مملوكة للـCubit. أُنجزت المقارنة التاريخية من المصدر القديم: HTML compact لمقاس 50×30 يستخدم title 8pt وprice 10pt وbarcode بحد 12mm؛ أما 70×50 فيستخدم title 13pt وprice 15pt وbarcode بحد 22mm. Raster renderer يستخدم أحجام أدوار ثابتة بالبكسل للمقاسين، ولا يغيرها بحسب أبعاد الملصق. لم يثبت التطابق المادي بعد. |
| 1 — الصور وCodec v2 | **منفذة برمجياً؛ CI قيد التحقق**: أضيف `PrintImageElement` وخلفية القالب وresolver ومحمّل 2 MiB يقبل PNG/JPEG/WebP ويرفض SVG، بحد 4096px و16,777,216 بكسل للصورة. `codecVersion=2` يقرأ v1؛ عمود DB `schema_version` يبقى 1 ومستقلاً. لا رفع/حذف أصول ولا Storage policy أو migration. |
| 2 — إدارة القوالب | **منفذة برمجياً؛ CI قيد التحقق**: route `/settings/printing/templates`، وCrudListScreen/AppFormDialog، وإنشاء/نسخ/إعادة تسمية/تفعيل/أرشفة/بحث/فرز وترقيم محلي. built-ins للقراءة فقط وقابلة للنسخ؛ لا hard delete. صلاحية `print.templates.manage` fail-closed. أضيفت اختبارات Cubit وWidget على 360/600/900/1200 مع RTL/LTR وlight/dark. المصدر يعيد حتى 500 صف دون query pagination، لذلك البحث والفرز والترقيم محلي. |
| 3 — محرر القوالب | **غير منفذ**: لا يوجد محرر قائمة عناصر ومعاينة وتعديلات غير محفوظة. |
| 4 — استيراد وتصدير JSON | **غير منفذ**: لا يوجد تدفق استيراد/تصدير أو fixtures واختبارات أمنية له. |
| 5 — تحقق الطابعات | **جزئي**: أضيفت قائمة تحقق مادية أدناه؛ قالب المعايرة المدمج والتحقق على أجهزة فعلية لم يُنجزا. |

## التحقق الآلي

آخر تشغيل كامل [50542219501](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50542219501) على SHA `fc83e9cda8c8581dd95932b3696cd2810f95bccf` فشل بسبب عدم شمول PrintImageElement في ProductPrintFields، وتصادم key enum باسم name، وplaceholder غير مترجم، وPNG fixture غير صالح، وتحذيرات null-safety. الإصلاحات واختبارات الانحدار مضمنة في التحديث الحالي؛ CI الجديد لم يكتمل بعد.

| الفحص | النتيجة |
|---|---|
| Analyze | نجاح |
| Full tests shard 0/5 | نجاح |
| Full tests shard 1/5 | نجاح |
| Full tests shard 2/5 | نجاح |
| Full tests shard 3/5 | نجاح |
| Full tests shard 4/5 | نجاح |
| CI gate | نجاح |
| Targeted test | تخطّاه workflow؛ الاختبارات المستهدفة مضمنة ضمن الشظايا الكاملة |

لم تُشغّل أوامر Flutter محلياً بناءً على توجيه المستخدم بالاعتماد على CI. نجاح CI لا يثبت اختبار الطباعة على ورق أو جهاز حقيقي.

## التحقق المادي

قائمة التحقق موجودة في [PRINT_PHYSICAL_CHECKLIST.md](../../testing/PRINT_PHYSICAL_CHECKLIST.md). لم تُسجل نتائج فعلية حتى تاريخ هذا التقرير. لم يتم التحقق من:

- طابعة ملصقات عبر Serial أو طابعة نظام.
- طابعة A4 أو حوار النظام.
- دقة القياس والإزاحات على الورق.
- تشكيل العربية والأرقام بعد الطباعة.
- مسح الباركود بعروض وحدات مختلفة.
- تشغيل فعلي على Windows أو Android أو Web.

## الخلفية والاعتماديات

- لم تُجرَ أي تغييرات على Supabase أو migrations أو RPC أو Storage policies.
- لم تُضف اعتماديات.
- عقد bucket `print-assets` موجود مسبقاً في `docs/backend/PRINT_TEMPLATES_BACKEND.md`؛ أضيف B-76 في `docs/backend/BACKEND_REQUESTS.md` لقرار حذف/تنظيف الأصول اليتيمة والتعويض عند نجاح الرفع وفشل حفظ القالب. لا تُرفع صور ولا تُحذف أصول ولا تتغير Storage policies ضمن هذا الفرع.

## قرار الدمج

يبقى PR #260 مفتوحاً كـ Draft وغير مدمج. المرحلتان 0 و1 والمرحلة 2 لإدارة القوالب منفذة برمجياً؛ CI على رأس الفرع الحالي ما زال مطلوباً بعد إصلاحات Analyze والاختبارات. محرر التصميم واستيراد/تصدير JSON والتحقق المادي خارج P4.1 أو لم تُنفذ بعد. هذا تسليم مرحلي وليس إغلاقاً نهائياً قبل CI أخضر على SHA واحد والاختبار المادي اليدوي. لا تدمج إلى `vscode` ولا تعلن اكتمال P4.1 قبل ذلك.


## P4.1 stage 2 checkpoint (not a final sign-off)

A management screen is implemented at /settings/printing/templates using shared CrudListScreen and AppFormDialog. Supported actions are create (new blank 50x30 label template), duplicate (built-in or custom), rename, activate/archive, search and name/type sort. Built-in templates remain immutable and are only duplicable; hard delete is absent because the backend contract defines archival via is_active=false.

The backend list API reads up to 500 rows without server-side search/sort/pagination. The client reuses that fetched collection and performs search/sort/page slicing locally. print.templates.manage is checked against get_my_access() before reads and writes; remote-stale cache state disables mutations. Tests cover query behavior, local sort/cache reuse, permission denial and stale read-only behavior.

This remains a checkpoint, not a final sign-off: responsive widget coverage and CI on the final PR SHA are pending. Do not merge until Analyze, all five shards and CI gate are green on that same SHA.
