> **تحديث 2026-12-02:** ملفات DEV-03 في هذا المجلد تخص B-42 التاريخي ولا تمثل migrations B-57/B-60. تم تطبيق B-57 وB-60 على مشروع الاختبار `mgtkjmkaydqrugvhplci` عبر migrations المسجلة في `DATA_MODEL.md §18`. لا تعِد تشغيلها من هذا المجلد؛ REST/JWT ما زال غير متحقق.

# DEV-03 — CAT-02 pending SQL artifacts

مسودات DEV-03 v1 + الملحق 03b. الحالة: **مطبَّق على مشروع الاختبار `mgtkjmkaydqrugvhplci` بتاريخ 2026-11-30 (01 و02)، ومُختبَر على مستوى SQL؛ غير متحقَّق (لا REST/JWT)**. لا تُنفَّذ على الإنتاج دون قرار المالك.

ترتيب التشغيل المرجعي: 00 ثم 01 ثم 02 ثم 03 ثم 03b.

- طُبّقت 01 و02 عبر `apply_migration` بعد إزالة سطري `begin;` و`commit;` منهما فقط، لأن الأداة تغلّف المعاملة. النسخ الموجودة هنا هي النصوص الأصلية حرفياً.
- لم تُنفّذ كتلة cleanup المعلّقة في 02؛ بيانات T43 ما زالت في الجداول المرجعية الحية.
- اختبار T4 في 03 يفشل حرفياً لأن `trg_materials_total` و`trg_check_color_components` مؤجّلان إلى COMMIT، بينما السكربت يتوقع الرفض قبل ذلك وينتهي بـROLLBACK. الملحق 03b يعالج التوقيت بـ`SET CONSTRAINTS ALL IMMEDIATE` ويضيف T6b. هذا عيب في الاختبار الأصلي، لا دليل على فشل دالة الحفظ.
- فروق v1 عن v0: مقارنة `updated_at` بدقة الميلي ثانية لعملاء Flutter Web/JS؛ رفض مفاتيح الحمولة العليا غير المعروفة و`header.status` و`header.variant_key` بـERP22؛ تحسين اختبارات 03 لتفادي اعتمادها على تقدم `now()` والتقاط SUPER_ADMIN تلقائياً، مع T2b/T8/T9؛ إضافة D11 لصلاحيات authenticated على `erp.*` وD12 لعدم وجود نسخة سابقة؛ وترتيب cleanup بحذف `product_variants` أولاً لوجود FK بلا cascade.

هذه الملفات مواد مرجعية واختبارية، وليست دعوة لإعادة تشغيل migrations على المشروع الحي أو الإنتاج.


## Migration 04 — حماية نوع الخاصية في CAT-02

أضيف `04_cat02_product_attribute_type_guard.sql` كملف migration مرجعي جديد. ينشئ trigger قبل INSERT/UPDATE على `product_attribute_values` ليتحقق من أن `attribute_id` مرتبط بـ `products.product_type_id` عبر `product_type_attributes`. هذا يحمي استدعاء `save_product_definition` والكتابة المباشرة معاً.

**الحالة في 2026-12-10:** فُحص المشروع `mgtkjmkaydqrugvhplci` للقراءة فقط. الأعمدة `products.product_type_id` و`product_type_attributes(product_type_id, attribute_id)` و`product_attribute_values(product_id, attribute_id)` موجودة؛ يوجد trigger حالي `trg_pav_guard`، لكن دالته لا تتحقق من علاقة نوع المنتج. لم تُكتشف صفوف مخالفة حالياً (0). RPC الحالي لا يفرض هذا الارتباط صراحة. migration 04 ما زالت غير مطبقة. لا تطبقها على الإنتاج دون موافقة المالك.
