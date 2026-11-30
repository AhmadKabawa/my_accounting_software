# تقرير إصلاحات Hardening وSidebar Polish

**التاريخ:** 2026-11-30  
**الفرع:** `integration/shell-sidebar-countries-colors-catalog-sort-ux`  
**النطاق:** إصلاحات CI المكتشفة، توحيد سلوك Sidebar، وتقوية تهريب بحث Brands.

## ملخص التنفيذ

- تم الحفاظ على مسار «نظرة عامة» كوجهة محددة عند مسار جذر القسم، مع اختبار Regression للـ Semantics.
- تم توحيد مظهر Sidebar: لا خطوط شجرية ولا شرائط مؤشر أمامية؛ عنصر محدد واحد فقط يستخدم التعبئة، وحد الشريط `outlineVariant`.
- تم تحديث `AppSidebarStyle` و`AppSidebar` و`AppDoubleSidebar` لإزالة مراجع الأعضاء المحذوفة وضبط مجموعات الهاتف والمجموعات في الشريط المزدوج.
- تم إضافة قرار `D-INT-SB-03` وتحديث قسم Sidebar القائم في `DESIGN_SYSTEM.md` دون إنشاء قسم مكرر.
- تم نقل تأكيد حذف SizeGroup إلى helper مشترك لتقليل `product_type_size_groups_section.dart` إلى الحد المعماري (250 سطراً).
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

- لا توجد بيئة Flutter محلية في هذه المهمة؛ لم يتم تشغيل التطبيق أو ادعاء تشغيل `flutter analyze` أو `flutter test` محلياً.
- خط الأساس الذي فُحص قبل إصلاحات هذه المهمة لم يكن أخضر: Run `46337925744` نجح فيه Analyze والتنسيق، وفشلت الاختبارات بسبب حد الأسطر واختبار AppTabs.
- Push Run `46339579770` وPR Run `46339585833` على SHA `682def144bda0883bae530fd1f9aebdcb1f6f129` فشلا في Analyze بسبب معاملات fake في اختبار Brands؛ تم إصلاح التوقيع بإضافة القيم الافتراضية في commit `2aab8654a405aaa062f6f9b4d896707d115f6fa9`.
- أُنشئ commit لاحق `55caecff4c4a50c8c5835f7e1558dd5704f7217b` لمراجعة/تثبيت توقعات اختبار PostgREST. لم يكن هناك تشغيل CI بعد هذين التعديلين عند كتابة هذه النسخة.
- **النتيجة النهائية:** تُستكمل بعد تشغيل CI على HEAD النهائي للفرع وعلى PR #42.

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

- PR #42 يبقى Draft إلى `vscode` لأغراض CI فقط؛ لا يُدمج ولا تتغير حالته.
- لا يتم دفع أي commit إلى `vscode`.
- لم تُنفذ أي Migration أو كتابة على Supabase.
