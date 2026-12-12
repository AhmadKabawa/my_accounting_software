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

تم تصحيح ملف `04_cat02_product_attribute_type_guard.sql` ليضيف فحص ملكية الخاصية داخل `erp.product_attribute_value_guard` عند INSERT أو تغيّر `attribute_id` أو `product_id`. يستخدم ERP27 / ATTRIBUTE_VALUE_INVALID ورسالة «الخاصية لا تتبع نوع المنتج» مع تفاصيل الخاصية ونوع المنتج. تحديث القيمة القديمة دون تغيير `attribute_id` أو `product_id` لا يخضع لفحص الملكية.

تحدّث migration أيضاً `save_product_definition` (توقيعها `bigint, timestamptz, jsonb`) لحذف القيم التي لا تتبع النوع الجديد بعد تحديث الرأس وقبل معالجة حمولة الخصائص، ضمن المعاملة نفسها. لا يضاف trigger مستقل على products.

**التحقق:** فحص قراءة Supabase `mgtkjmkaydqrugvhplci` أظهر 0 صفوف مخالفة ووجود الأعمدة والمشغّل المتوقع. تم تنفيذ اختبار SQL تجريبي كامل داخل معاملة `ROLLBACK` بعد تعديل الترحيل ليتطابق مع دالة الحفظ الفعلية `public.save_product_definition(bigint,timestamptz,jsonb)`؛ مرّت الحالات الخمس دون أخطاء. لم تُطبّق التغييرات بصورة دائمة على قاعدة البيانات. `ATTRIBUTE_VALUE_INVALID` مربوط مسبقاً بـ `ErpErrorKeys.attributeValueInvalid`.

اختبارات الانحدار: `04_cat02_product_attribute_type_guard_tests.sql` — خمس حالات مع rollback (إسناد صحيح، رفض نوع آخر، رفض نقل قيمة إلى منتج بنوع مختلف، تعديل قيمة legacy دون تغيير الخاصية، وتغيير النوع مع تنظيف القيم القديمة).

## Migration 08 — Finance currencies and exchange rates

File: `08_finance_currency_country_and_latest_rates_view.sql`.

**Pending; not applied to any database by this task.** It adds nullable, non-unique `currencies.country_id` with an FK and index, the `finance_currency_update_guard()` trigger, and the `v_latest_approved_exchange_rates` invoker view. The finance UI depends on the new country column and latest-rates view: apply and verify this migration in the intended environment **before merging** the finance feature PR. Do not apply it to production as part of this task. After application, refresh `DATA_MODEL.md` from the catalog and run the SQL checks in the migration review.


## Migration 09 — PRICING default price list (pending)
`09_pricing_default_price_list.sql` checks the current default-row count before creating the partial unique index, then installs `public.set_default_price_list(bigint)` as SECURITY INVOKER with `pricing.manage`. The RPC serializes switches and updates the previous and next defaults in one transaction. Run `09_pricing_default_price_list_tests.sql` on an isolated test database after applying the migration there.

**Not applied to production. This migration must be applied and its preflight/data checks resolved before merging the feature.** The current production default-row count has not been queried from this repository session.


## Migration 10 — تبويب تسعير المنتج

الملفات:
- `10_pricing_product_tab.sql`
- `10_pricing_product_tab_tests.sql`

**الحالة: معلّقة؛ لم تُطبّق على أي قاعدة بيانات.** ترتيب التطبيق الإلزامي: Migration 09 ثم Migration 10. اختبارات 10 rollback-only وتُشغّل على قاعدة اختبار معزولة بعد تطبيق 09 و10؛ لا تنفذها على الإنتاج.

تضيف الدفعة:
- قراءة موحدة لتسعير متغيرات المنتج، مع معالجة ERP15 لكل متغير وإرجاع `NO_RATE` دون إسقاط بقية الصفوف.
- تعميم/مسح السعر اليدوي على مجموعة متغيرات، مع استخدام عملة قائمة الأسعار فقط، وإغلاق المفتوح وحذف المستقبل داخل معاملة RPC واحدة.
- معاينة تكلفة تعتمد معادلة إعادة التقييم في `set_variant_cost`، وتعيد فرق التقييم مجمّعاً بعد التقريب لكل فرع. `p_new_cost` مقوم بالعملة الأساسية لعدم وجود معامل عملة في عقد المعاينة.

لا تُعدّل هذه الدفعة `set_model_price` أو `set_model_cost` أو `set_variant_cost` أو دوال الحل الحالية. لا تُطبق migration ضمن مهمة تطوير Flutter.


## Product pricing tab — ترتيب الهجرات

- 10_pricing_product_tab.sql ثم 11_pricing_tab_rule_price.sql.
- ملف الاختبارات 11_pricing_tab_rule_price_tests.sql يُشغّل في قاعدة اختبار معزولة بعد تطبيق الهجرتين 10 و11، ويجري ROLLBACK.
- Migration 11 ملف pending فقط في هذا التغيير؛ لم تُطبّق على قاعدة البيانات ولا تُنفّذ تلقائياً من التطبيق أو CI.
