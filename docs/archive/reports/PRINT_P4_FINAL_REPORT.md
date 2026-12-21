# تقرير P4 — حالة التنفيذ والتحقق

## الملخص التنفيذي

هذا التقرير هو سجل P4.1 السابق ونقطة انطلاق P4.2. ثبت أن رأس PR #260 (`bdce5e611812f7282696ae03dcbf665cd27f54ec`) موجود كسلف في فرع التكامل الحالي `integration/v2-intake-print-picker-combined-2`؛ أي إن تغييرات P4.1 مدمجة في فرع التكامل، وإن ظل PR #260 نفسه Draft وموجهاً إلى `vscode` ولم يُدمج هناك.

- فرع P4.2: `feat/print-p4-2-editor-import-export`، منشأ من رأس `integration/v2-intake-print-picker-combined-2`.
- دليل CI أخضر لـP4.1: [Run #13631 / 50543865222](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50543865222) على SHA واحد `bdce5e611812f7282696ae03dcbf665cd27f54ec`؛ النتيجة success.
- لا يُنقل هذا الدليل إلى تغييرات P4.2؛ يلزم CI أخضر كامل على SHA واحد لكل checkpoint من P4.2 قبل الانتقال إلى المرحلة التالية.
- لا يوجد ادعاء بأن P4.1 دُمج في `vscode` أو `main`; لم تُكتب إليهما أي تغييرات هنا.

## ما أُنجز في هذه الجولة

### إصلاح السعر

- أزيل رسم المستطيل الأسود والنص الأبيض المفروض على كل `PrintMoneyValue` في `PrintTemplateRenderer`.
- أصبح السعر يُرسم كنص أسود على خلفية بيضاء مثل بقية النصوص.
- أضيف اختبار انحدار يتحقق من تباين منطقة السعر.
- **قرار تصميمي موثق:** المقارنة التاريخية في المصدر القديم أظهرت أن HTML compact يستخدم title 8pt وprice 10pt وbarcode بحد 12mm لمقاس 50×30، ويستخدم title 13pt وprice 15pt وbarcode بحد 22mm لمقاس 70×50. أما Raster renderer فيستخدم أحجام أدوار ثابتة بالبكسل ولا يغيرها بحسب أبعاد الملصق. لذلك اعتمدنا سلوك السعر الحالي (نص أسود على خلفية بيضاء، بلا مستطيل أسود مفروض) كقرار تصميمي موحد بدلاً من تقليد تباين تاريخي مختلف بين مساري HTML وRaster. **التطابق المادي لم يثبت**؛ يحتاج طباعة وقياساً فعلياً على المقاسين.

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
| 1 — الصور وCodec v2 | **مدمجة برمجياً في فرع التكامل؛ CI P4.1 أخضر على SHA `bdce5e611812f7282696ae03dcbf665cd27f54ec`**: أضيف `PrintImageElement` وخلفية القالب وresolver ومحمّل 2 MiB يقبل PNG/JPEG/WebP ويرفض SVG، بحد 4096px و16,777,216 بكسل للصورة. `codecVersion=2` يقرأ v1؛ عمود DB `schema_version` يبقى 1 ومستقلاً. لا رفع/حذف أصول ولا Storage policy أو migration. |
| 2 — إدارة القوالب | **مدمجة برمجياً في فرع التكامل؛ CI P4.1 أخضر على SHA `bdce5e611812f7282696ae03dcbf665cd27f54ec`**: route `/settings/printing/templates`، وCrudListScreen/AppFormDialog، وإنشاء/نسخ/إعادة تسمية/تفعيل/أرشفة/بحث/فرز وترقيم محلي. built-ins للقراءة فقط وقابلة للنسخ؛ لا hard delete. صلاحية `print.templates.manage` fail-closed. أضيفت اختبارات Cubit وWidget على 360/600/900/1200 مع RTL/LTR وlight/dark. المصدر يعيد حتى 500 صف دون query pagination، لذلك البحث والفرز والترقيم محلي. |
| 3 — محرر القوالب | **منفذ برمجياً في P4.2**: محرر متجاوب، معاينة عبر PrintComposer/PrintTemplateRenderer، undo/redo محدود، حارس التعديلات غير المحفوظة، built-ins للقراءة فقط مع مسار النسخ. CI على رأس P4.2 النهائي مطلوب. |
| 4 — استيراد وتصدير JSON | **منفذ برمجياً في P4.2**: envelope مضبوط، استيراد آمن محدود الحجم/العمق، تحقق عبر PrintTemplateCodec فقط، ترحيل v1، فحص المسارات والأسماء والصلاحيات، وحفظ كقالب جديد فقط. Push وPR CI أخضران على SHA `748b401fb9cdb0ece63f972f75ff0ae8f66e2e22`. |
| 5 — قالب المعايرة والتحقق | **القالب واختبار الرسم والتكامل مع PrintComposer مضافة؛ CI بعد آخر الإصلاحات قيد الانتظار** على SHA `6ce88b6ded2a50058ad2efde02f5b8cf6f267968`. الطباعة والقياس والمسح الفعلي ما زالت غير مختبرة وتحتاج تنفيذ المالك. |

## التحقق الآلي

آخر تشغيل كامل ناجح لـP4.1 هو [50543865222](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50543865222) على SHA `bdce5e611812f7282696ae03dcbf665cd27f54ec`. تحقق P4.2 للمرحلة الرابعة: [Push 50688877926](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50688877926) و[PR 50688884498](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50688884498) نجحا بالكامل على SHA `748b401fb9cdb0ece63f972f75ff0ae8f66e2e22` (Analyze + shards 0–4 + CI gate).

فشل CI الأول لقالب المعايرة على SHA `4bc2902b8663d147a76a09c95563f4d7d91f1d23` في اختبار أبعاد الصورة فقط: الاختبار توقع 283×425 بينما دالة renderer تستخدم ceil فالناتج الصحيح 284×426 عند 72 DPI. تم تصحيح التوقعات. كما كشفت مراجعة تدفق الطباعة أن معرّفات الباركود التجريبية لم تكن في ProductPrintFields.registry؛ رُبطت العناصر الثلاثة بحقل `barcode` المسجل، وأضيف اختبار تكامل يمر عبر `ProductPrintFields.registry` و`PrintComposer` ثم renderer.

التحقق بعد هذه الإصلاحات يجري على SHA `6ce88b6ded2a50058ad2efde02f5b8cf6f267968`: [Push 50692763717](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50692763717) و[PR 50692768603](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50692768603). كلا التشغيلين كان pending ولم تظهر وظائفهما عند آخر تحديث؛ لذلك لا توجد نتيجة نجاح نهائية للمرحلة الخامسة بعد.

| الفحص | النتيجة |
|---|---|
| P4.2 Stage 4 — Analyze + shards 0–4 + CI gate | نجاح على SHA المرحلة 4 |
| P4.2 Stage 5 — Analyze + shards 0–4 + CI gate | قيد الانتظار بعد الإصلاحات |
| Targeted test | تخطّاه workflow؛ الاختبارات المستهدفة مضمنة ضمن الشظايا الكاملة |

لم تُشغّل أوامر Flutter محلياً؛ التحقق الآلي المعتمد هنا هو CI. نجاح CI لا يثبت اختبار الطباعة على ورق أو جهاز حقيقي.

## التحقق المادي

قائمة التحقق موجودة في [PRINT_PHYSICAL_CHECKLIST.md](../../testing/PRINT_PHYSICAL_CHECKLIST.md)، وتتضمن قالب المعايرة المدمج `builtin.calibration.print` وسجل نتائج بأعمدة الجهاز والاتصال والمقاس والنتيجة والملاحظات. لم تُسجل نتائج فعلية حتى تاريخ هذا التقرير. لم يتم التحقق من:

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

PR #260 بقي Draft ولم يُدمج إلى `vscode`، لكن تغييرات رأسه موجودة في فرع التكامل الحالي، وCI الخاص برأس P4.1 أخضر على SHA `bdce5e611812f7282696ae03dcbf665cd27f54ec`. محرر التصميم واستيراد/تصدير JSON وقالب المعايرة منفذة برمجياً في P4.2؛ يبقى إغلاق المرحلة الخامسة معلقاً على CI الأخضر على SHA `6ce88b6ded2a50058ad2efde02f5b8cf6f267968`، كما يبقى إغلاق P4 النهائي معلقاً على الطباعة الفعلية وقياس الأبعاد والإزاحات ومسح الباركود ومراجعة العربية على الورق.


## P4.1 stage 2 checkpoint (not a final sign-off)

A management screen is implemented at /settings/printing/templates using shared CrudListScreen and AppFormDialog. Supported actions are create (new blank 50x30 label template), duplicate (built-in or custom), rename, activate/archive, search and name/type sort. Built-in templates remain immutable and are only duplicable; hard delete is absent because the backend contract defines archival via is_active=false.

The backend list API reads up to 500 rows without server-side search/sort/pagination. The client reuses that fetched collection and performs search/sort/page slicing locally. print.templates.manage is checked against get_my_access() before reads and writes; remote-stale cache state disables mutations. Tests cover query behavior, local sort/cache reuse, permission denial and stale read-only behavior.

This remains a checkpoint, not a final sign-off: responsive widget coverage and CI on the final PR SHA are pending. Do not merge until Analyze, all five shards and CI gate are green on that same SHA.


## P4.2 — checkpoint 0 (2026-12-20)

- أساس العمل: `integration/v2-intake-print-picker-combined-2`؛ ثبت أن `bdce5e611812f7282696ae03dcbf665cd27f54ec` سلف في تاريخ الفرع، وP4.1 لا يعاد تنفيذه.
- B-76: لا يضيف تطبيق Flutter رفعاً أو حذفاً للأصول. يقتصر اختيار الصور على مفاتيح أصول موجودة؛ يبقى زر/مسار الرفع معطلاً مع سبب مرئي حتى حسم B-76. لا Storage changes أو migrations.
- المرحلة 3 (المحرر): منفذة برمجياً، ومشمولة في تحقق P4.2.
- المرحلة 4 (JSON): منفذة برمجياً؛ Push وPR CI أخضران بالكامل على SHA `748b401fb9cdb0ece63f972f75ff0ae8f66e2e22`.
- المرحلة 5 (المعايرة): أضيف القالب المدمج `builtin.calibration.print` واختبار الرسم، وعدم قابلية تعديل مجموعة built-ins، واختبار تكامل للباركود عبر سجل الحقول وPrintComposer. أُصلح توقع أبعاد الرسم الخاطئ (ceil: 284×426 عند 72 DPI)، وصُححت معرّفات الباركود لتستخدم حقل `barcode` المسجل. CI بعد الإصلاحات على SHA `6ce88b6ded2a50058ad2efde02f5b8cf6f267968` قيد الانتظار.
- لا توجد نتائج طباعة/قياس/مسح فعلية مسجلة؛ تبقى قائمة التحقق اليدوية إلزامية.
- القيود محفوظة: B-76 مفتوح، لا رفع/حذف أصول، لا Storage changes أو migrations أو DML أو pubspec changes، ولا دمج أو دفع إلى vscode/main.
