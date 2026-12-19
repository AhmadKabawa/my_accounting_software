# تقرير P4 — حالة التنفيذ والتحقق

## الملخص التنفيذي

هذا الفرع يحتوي إصلاحات وتحسينات قابلة للتحقق في محرك الطباعة وتبويب الطباعة، لكنه **لا ينجز نطاق P4 الكامل** الوارد في طلب التنفيذ. تبقى إدارة القوالب ومحررها واستيراد/تصدير JSON ودعم الصور وإعدادات الطباعة المعاد هيكلتها غير منفذة. لذلك يبقى PR #254 مسودة ولا يُدمج على أنه P4 مكتمل.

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
| 0 — انحرافات P3 | **جزئي**: إصلاحات renderer والسعر والجاهز فقط موجودة من P3. في P4.1 أضيف PrinterSettingsValidator وPrinterDeviceCatalog وربط شاشة الإعدادات بهما، واختبارات تحقق الإعدادات واكتشاف الأجهزة وحفظ/استعادة الدور. سُجلت أخطاء عمليات الشاشة، وأصبحت أخطاء اكتشاف الأجهزة قابلة للانتشار بدلاً من إظهار قائمة ناقصة بصمت. لكن شاشة الإعدادات ما زالت StatefulWidget وليست PrintSettingsCubit مستقلاً، كما أن PrinterSettingsStore.read ما زال يحوّل فشل القراءة إلى null بعد التسجيل؛ يحتاج عقد نتيجة/فشل صريحاً كي لا يختلط فشل التخزين بالإعداد الافتراضي. لم تُثبت بعد اختبارات تغيير الجهاز/المنفذ وWeb Serial. المقارنة التاريخية للسعر غير منفذة. |
| 1 — الصور وCodec v2 | **غير منفذ**: لا يوجد `PrintImageElement` أو خلفية قالب أو محمّل صور محدود/متحقق أو ترحيل codec إلى v2 مع قراءة v1. لم يبدأ تنفيذ هذه المرحلة. |
| 2 — إدارة القوالب | **غير منفذ**: لا توجد شاشة `/settings/printing/templates` ولا CRUD/تكرار/إعادة تسمية/تفعيل/أرشفة/بحث وفرز. الموجود حالياً شاشة إعدادات الطابعة فقط. لم يبدأ تنفيذ هذه المرحلة. |
| 3 — محرر القوالب | **غير منفذ**: لا يوجد محرر قائمة عناصر ومعاينة وتعديلات غير محفوظة. |
| 4 — استيراد وتصدير JSON | **غير منفذ**: لا يوجد تدفق استيراد/تصدير أو fixtures واختبارات أمنية له. |
| 5 — تحقق الطابعات | **جزئي**: أضيفت قائمة تحقق مادية أدناه؛ قالب المعايرة المدمج والتحقق على أجهزة فعلية لم يُنجزا. |

## التحقق الآلي

نجح تشغيل GitHub Actions [50521957621](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50521957621) على commit `a9a6a4523dd9ca647eae7b078e01334b53320f36` قبل توسعة PrinterDeviceCatalog واختباراته. لا توجد نتيجة تشغيل مرتبطة برأس الفرع الحالي قبل تحديث التقرير؛ لذا النتيجة أدناه تاريخية وليست تحققاً من أحدث SHA:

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

قائمة التحقق موجودة في [PRINT_PHYSICAL_CHECKLIST.md](../testing/PRINT_PHYSICAL_CHECKLIST.md). لم تُسجل نتائج فعلية حتى تاريخ هذا التقرير. لم يتم التحقق من:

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

يبقى PR #260 مفتوحاً كـ Draft وغير مدمج. المرحلة 0 جزئية، والمرحلتان 1 و2 غير منفذتين؛ لذلك هذا تسليم جزئي وليس إغلاقاً لـ P4.1. يجب إكمال cubit وعقد أخطاء التخزين واختبارات التغيير/الحفظ/الاستعادة ومقارنة السعر التاريخية، ثم تنفيذ المرحلتين 1 و2 في commits مستقلة، وتشغيل Analyze + shards 0–4 + CI gate أخضر على SHA واحد. لا تدمج إلى `vscode` ولا تعلن اكتمال P4.1 قبل ذلك.

## P4.1 checkpoint update — supersedes earlier stage-status text above

Stage 0 is implemented in code: `PrinterSettingsCubit`, DI/screen integration, explicit read/write/reset/device-discovery failures, and tests for role switching, ports, Web Serial and storage failures. The latest PR run `50538061147` passed Analyze and shards 0–3; shard 4 exposed a test-fixture defect in the reset failure test. The fixture has been corrected on temporary branch `work/print-p4-1-continuation` by seeding a valid stored settings JSON so delete reaches the failing write.

Stage 1 is implemented on the temporary branch, pending CI and transfer to PR #260: `PrintImageElement`, template background, codec v2 with v1 read compatibility and explicit migration, database/codec schema version separation, bounded image loader (2 MiB, PNG/JPEG/WebP only, SVG rejected, pixel and asset-count limits), and rendering with contain/cover/fill. No Storage upload/delete or policy changes were made.

Historical comparison: the deleted HTML renderer used compact typography for 50x30 (title 8pt, price 10pt, barcode max 12mm) and larger typography for 70x50 (title 13pt, price 15pt, barcode max 22mm). The raster renderer used fixed role sizes in pixels for both sizes, with black-on-white price text and a profile width defaulting to 480 dots. Current templates are not claimed to be visually identical; physical print parity remains unverified.

Stage 2 template management CRUD is still not implemented. PR #260 remains Draft and unmerged. Temporary work branch SHA before this documentation update: `280e76d04b778c284d412f177d2441bc63c31cc9`.


## P4.1 stage 2 checkpoint (not a final sign-off)

A management screen is now implemented on the temporary continuation branch: /settings/printing/templates, using the shared CrudListScreen and AppFormDialog. Supported actions are create (new blank 50x30 label template), duplicate (built-in or custom), rename, activate/archive, search and name/type sort. Built-in templates remain immutable and are only duplicable; hard delete is intentionally absent because the backend contract defines archival via is_active=false.

The backend list API currently reads up to 500 rows without server-side search/sort/pagination. The client reuses that fetched collection and performs search/sort/page slicing locally. print.templates.manage is checked against get_my_access() before reads and writes; remote-stale cache state disables mutations. Tests were added for query behavior, local sort/cache reuse, permission denial and stale read-only behavior.

This remains a checkpoint, not a final sign-off: responsive widget coverage and CI on the final PR SHA are pending. Do not merge until Analyze, all five shards and CI gate are green on that same SHA.
