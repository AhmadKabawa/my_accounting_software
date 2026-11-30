# تقرير إصلاحات Hardening وSidebar Polish

**التاريخ:** 2026-11-30  
**الفرع:** `integration/shell-sidebar-countries-colors-catalog-sort-ux`  
**النطاق:** إصلاحات CI المكتشفة، توحيد سلوك Sidebar، وتقوية تهريب بحث Brands.

## ملخص التنفيذ

- تم الحفاظ على مسار «نظرة عامة» كوجهة محددة عند مسار جذر القسم، مع اختبار Regression للـ Semantics.
- تم توحيد مظهر Sidebar: لا خطوط شجرية ولا شرائط مؤشر أمامية؛ عنصر محدد واحد فقط يستخدم التعبئة، وحد الشريط `outlineVariant`.
- تم تحديث `AppSidebarStyle` و`AppSidebar` و`AppDoubleSidebar` لإزالة مراجع الأعضاء المحذوفة وضبط مجموعات الهاتف والمجموعات في الشريط المزدوج.
- تم إضافة قرار `D-INT-SB-03` وتحديث قسم Sidebar القائم في `DESIGN_SYSTEM.md` دون إنشاء قسم مكرر.
- تم نقل تأكيد حذف SizeGroup إلى helper مشترك لتقليل `product_type_size_groups_section.dart` إلى 248 سطراً بعد تنسيق CI، ضمن الحد المعماري (250 سطراً).
- تم تقوية تهريب مدخلات بحث Brands عبر `PostgrestValue.escapeLike`، مع اختبار للوصف المتوقع لـ LIKE وطبقة اقتباس PostgREST.
- لم تُعدّل ملفات الألوان أو `ColorsCapabilities.serverHue` أو طلبات Backend الخاصة بالألوان.

## تفاصيل Sidebar

### السلوك والتصميم

- صف «نظرة عامة» هو العنصر المحدد عند مسار جذر القسم؛ صف القسم الرئيسي يبقى مفتاح Accordion.
- الأب النشط لا يأخذ تعبئة مستقلة؛ العنصر المحدد وحده يأخذ `primaryContainer/onPrimaryContainer`.
- لا خط شجرة ولا شرائط مؤشر؛ حد Sidebar من `outlineVariant`.
- نقطة صغيرة قبل chevron لا تظهر إلا للمجموعة المطوية التي تحتوي الصفحة النشطة.
- تم الحفاظ على Semantics الخاصة بـ expanded/collapsed والحركات المعتمدة على `AppMotion`.

### الاختبارات

- اختبار Regression لمسار Overview وSemantics موجود.
- اختبارات children تغطي تعبئة العنصر النشط وعدم ظهور خطوط/مؤشرات الأب.
- اختبار Style يغطي تباين الألوان وعقد لون حد Sidebar.
- يجب اعتماد نتيجة هذه الاختبارات من CI النهائي؛ لم يُشغّل Flutter محلياً.

## إصلاحات CI المساندة

1. **Product Type Size Groups:** استخراج دالة تأكيد الحذف إلى `product_type_detail_section_helpers.dart` وإزالة النسخة المحلية، حتى لا يتجاوز ملف القسم حد 250 سطراً.
2. **AppTabs regression test:** استخدام محددات Tab ثابتة بدلاً من الاعتماد على نصوص الترجمة في الاختبار.
3. **Brands API fake:** إضافة القيم الافتراضية المطابقة لتنفيذ `IApiClient.getPaginated` الفعلي (`parser = PaginatedParserPresets.supabase` و`page = 1` و`limit = 20`) مع إبقاء المعاملات اختيارية كما في الواجهة.
4. **PostgREST LIKE escaping:** تغطية wildcard `*` وميتا-محارف LIKE (`%` و`_`) وطبقة الاقتباس. تم التحقق من نص الاختبار بعد التعديل؛ النتيجة النهائية تعتمد على CI.

## التحقق

لم يتم تشغيل Flutter محلياً؛ النتائج التالية من GitHub Actions على Flutter 3.38.1:

- خط الأساس السابق لم يكن أخضر: Run \`46337925744\` نجح فيه Analyze والتنسيق، وفشلت الاختبارات بسبب حد الأسطر واختبار AppTabs. عولج السببان دون تعطيل الاختبارات.
- Push Run [\`46340551595\`](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/46340551595) على SHA \`56944cd122df7c993df104f95fc6a59c8906cec6\`: **نجاح** التنسيق والتحليل وجميع الاختبارات؛ \`1854 tests passed\`.
- PR Run [\`46340558523\`](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/46340558523) على SHA نفسه: **نجاح** فحص التنسيق والتحليل وجميع الاختبارات؛ \`1854 tests passed\`.
- عولج فشل Analyze السابق في fake Brands بإضافة القيم الافتراضية المطابقة لتنفيذ \`IApiClient.getPaginated\` الفعلي في commit \`2aab8654a405aaa062f6f9b4d896707d115f6fa9\`.
- بعد تنسيق CI، ملف \`product_type_size_groups_section.dart\` أصبح 248 سطراً؛ واختبار العمارة اجتاز ضمن الاختبارات الـ1854.
- اختبار Sidebar Light/Dark وفحوص WCAG وRegression الخاصة بـ Overview اجتازت ضمن التشغيلين النهائيين.

## تصنيف التحقق

| المجال | التصنيف |
|---|---|
| Analyze وDart formatting | مُتحقَّق بـ CI |
| كامل الاختبارات (1854) | مُتحقَّق بـ CI |
| Sidebar Regression وWCAG Light/Dark | مُتحقَّق بـ CI |
| حد Size Groups (248/250) | مُتحقَّق بـ CI |
| Brands LIKE escaping | مُتحقَّق بـ CI |
| مراجعة التغييرات والقرار D-INT-SB-03 | بقراءة الكود |
| الفحص البصري للـ Sidebar على Chrome | غير مُتحقَّق (يحتاج متصفح) |
| أي تغيير أو نشر Backend/Supabase | لم يُنفذ؛ لا Migration أو كتابة |

## تصنيف التحقق

| المجال | التصنيف |
|---|---|
| مراجعة الكود والتعديلات المذكورة | بقراءة الكود |
| عدد أسطر قسم Size Groups (≤250) | بقراءة الكود؛ يحتاج CI لتأكيد اختبار العمارة |
| Sidebar Regression وWCAG Light/Dark | غير مُتحقّق حتى نجاح CI؛ التحقق البصري يحتاج متصفح |
| PostgREST escapeLike | بقراءة الكود؛ يحتاج CI للاختبار |
| Colors Hue وBackend | لم يتغيرا؛ التحقق الحي من Supabase خارج نطاق هذه التعديلات |
| الفحص البصري للـ Sidebar على Chrome | غير مُتحقّق (يحتاج متصفح) |

## حدود التسليم

- PR #42 يبقى Draft إلى `vscode` لأغراض CI فقط؛ التشغيلان النهائيان ناجحان، ولا يُدمج ولا تتغير حالته.
- لا يتم دفع أي commit إلى `vscode`.
- لم تُنفذ أي Migration أو كتابة على Supabase.
