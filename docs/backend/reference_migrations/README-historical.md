> **Migration 74 (2026-12-28):** مطبّقة على مشروع الاختبار فقط، version `20261228131546`. [الأرشيف والتحقق](../applied_migrations/2026-12-28/reports/74_pos_shift_expenses_verification.md). لا تعِد تطبيقها. 75 مطبّقة على الاختبار فقط، version `20261228133147`. [التحقق والأرشيف](../applied_migrations/2026-12-28/reports/75_pos_shift_history_verification.md). لا تعِد تطبيقها.

> **FX-71 (2026-12-26):** نُقلت ملفات `71_fx_rate_field` (migration وrollback وtests) إلى [الأرشيف المطبّق](../applied_migrations/2026-12-26/README.md) بعد مطابقة SQL مع سجل Supabase وتشغيل اختبار rollback-only بنجاح. لا تُعد تشغيل migration أو اختبارها من هذا المجلد؛ راجع README الأرشيف وشرط rollback قبل أي إجراء.

> نُقلت ترحيلات FX من 53 إلى 70 واختباراتها إلى [سجل الترحيلات المطبّقة في 2026-12-25](../applied_migrations/2026-12-25/README.md) بعد مطابقتها مع سجل مشروع الاختبار.

> **تحديث 2026-12-20:** متابعة B2 (RPC حفظ مسودة الشراء، شرط تكلفة الرصيد الافتتاحي، حارس مستودع بند الشراء، وتقوية حماية بنود المستندات المرحلة) مطبّقة بالفعل على مشروع الاختبار. أرشيف الحالة الحالية موجود في [applied_migrations/2026-12-20](../applied_migrations/2026-12-20/README.md). لا تُعاملها كهجرات معلقة ولا تُعد تشغيلها على المشروع الحي.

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

**الحالة: مطبّق جزئياً على مشروع الاختبار `mgtkjmkaydqrugvhplci`** بالإصدار `20261212213318`؛ طُبّقت دالة الحماية `erp.product_attribute_value_guard` فقط. يحمي المشغّل إسناد خاصية لا تنتمي إلى نوع المنتج عند INSERT أو تغيير `attribute_id` أو `product_id`، ويتحقق من نشاط الخاصية ونوع القيمة ومجموعة الخيارات.

لا يعيد ملف SQL المرجعي تعريف `public.save_product_definition` ولا يحذف/يعيد منح صلاحياتها؛ نسخة B-57 المطبّقة أحدث ويجب الحفاظ عليها. **تنظيف قيم الخصائص القديمة عند تغيير نوع المنتج غير مطبّق**، ولا يُنفّذ ضمن هذا التغيير.

اختبارات الانحدار الأربع المتبقية تغطي: الإسناد الصحيح، رفض خاصية من نوع آخر، رفض نقل قيمة إلى منتج بنوع آخر، والسماح بتعديل قيمة legacy دون تغيير الخاصية. لا يوجد اختبار أو ادعاء لتنظيف القيم عند تغيير النوع.

## Migration 08 — Finance currencies and exchange rates

**الحالة: مطبّق على مشروع الاختبار `mgtkjmkaydqrugvhplci`** بالإصدار `20261212213308` (`finance_currency_country_and_latest_rates_view`). يشمل `currencies.country_id` الاختياري وفهرسه وFK إلى `countries(id)`، وحارس تحديث العملات `finance_currency_update_guard()` ومشغّله، والعرض `v_latest_approved_exchange_rates` لأحدث سعر معتمد لكل زوج مرتب.

## Migration 09 — PRICING default price list (مطبّق على مشروع الاختبار)
`09_pricing_default_price_list.sql` checks the current default-row count before creating the partial unique index, then installs `public.set_default_price_list(bigint)` as SECURITY INVOKER with `pricing.manage`. The RPC serializes switches and updates the previous and next defaults in one transaction. Run `09_pricing_default_price_list_tests.sql` on an isolated test database after applying the migration there.

**Applied to test project `mgtkjmkaydqrugvhplci` as migration `20261211230933`. Production was not touched. The migration file remains a reference artifact; do not reapply it as part of this task.


## Migration 10 — تبويب تسعير المنتج

الملفات:
- `10_pricing_product_tab.sql`
- `10_pricing_product_tab_tests.sql`

**الحالة: مطبّقة على مشروع الاختبار `mgtkjmkaydqrugvhplci` بالإصدار `20261211231811` بعد 09. اختبارات 10 rollback-only؛ لم تُشغّل ضمن مهمة المزامنة الحالية، ولا تنفذها على الإنتاج.

تضيف الدفعة:
- قراءة موحدة لتسعير متغيرات المنتج، مع معالجة ERP15 لكل متغير وإرجاع `NO_RATE` دون إسقاط بقية الصفوف.
- تعميم/مسح السعر اليدوي على مجموعة متغيرات، مع استخدام عملة قائمة الأسعار فقط، وإغلاق المفتوح وحذف المستقبل داخل معاملة RPC واحدة.
- معاينة تكلفة تعتمد معادلة إعادة التقييم في `set_variant_cost`، وتعيد فرق التقييم مجمّعاً بعد التقريب لكل فرع. `p_new_cost` مقوم بالعملة الأساسية لعدم وجود معامل عملة في عقد المعاينة.

لا تُعدّل هذه الدفعة `set_model_price` أو `set_model_cost` أو `set_variant_cost` أو دوال الحل الحالية. لا تُطبق migration ضمن مهمة تطوير Flutter.


## Product pricing tab — ترتيب الهجرات

- 10_pricing_product_tab.sql ثم 11_pricing_tab_rule_price.sql.
- ملف الاختبارات 11_pricing_tab_rule_price_tests.sql يُشغّل في قاعدة اختبار معزولة بعد تطبيق الهجرتين 10 و11، ويجري ROLLBACK.
- Migration 11 مطبّقة على مشروع الاختبار بالإصدارين `20261212213351` و`20261212213411` (إصلاح نوع الإرجاع). ملفات SQL هنا مرجعية ولا تُعاد تطبيقها تلقائياً.

## Migration 12 — currencies.created_at

**الحالة: مطبّق على مشروع الاختبار `mgtkjmkaydqrugvhplci`.** يضيف `public.currencies.created_at timestamptz NOT NULL DEFAULT now()` مع `IF NOT EXISTS` ثم يرسل `NOTIFY pgrst, 'reload schema'`. ملف `12_finance_currency_created_at.sql` مرجع للتوثيق فقط؛ لا تنفذه ضمن مزامنة المستودع. الإنتاج لم يُمس.

الاختبارات `12_finance_currency_created_at_tests.sql` rollback-only وتتحقق من وجود العمود وكونه `NOT NULL` وله default. **لم تُشغّل اختبارات SQL في هذه المهمة.**

## حدود التحقق

- جميع migrations المالية المذكورة مطبّقة على مشروع الاختبار فقط؛ الإنتاج لم يُمس.
- لم يُتحقق من REST/PostgREST أو JWT عبر التطبيق.
- اختبارات SQL في هذا المجلد لم تُشغّل ضمن مهمة المزامنة.
- تنظيف الخصائص عند تغيير نوع المنتج غير مطبّق.

## PRICE-3 — Market cost (pending; not applied)

- Run `13_market_cost.sql` before `14_pricing_rules_market_cost.sql` in an isolated test database.
- `13_market_cost_tests.sql` and `14_pricing_rules_market_cost_tests.sql` are rollback-only contract checks.
- Migration 14 requires a live comparison of `pg_get_functiondef('public.resolve_price(...)')` before application. The repository has no archived source for that deployed function. Its guarded patch aborts if the expected `erp.resolve_cost_basis` call is not found.
- No migration in this PRICE-3 branch has been applied to Supabase. Production and test projects are unchanged.

## Migration 61 — PUR-04 purchase return draft

Applied to the approved test project on 2026-12-28. The registered [draft save and refund link RPC](../applied_migrations/2026-12-28/migrations/61_purchase_return_draft.sql),
[rollback](../applied_migrations/2026-12-28/rollbacks/61_purchase_return_draft_rollback.sql), and
[transactional SQL checks](../applied_migrations/2026-12-28/tests/61_purchase_return_draft_tests.sql) are archived; do not reapply.
REST/JWT verification remains open; the previous pending status is superseded.


## Migration 80 — C2 POS debt collection (applied on test only)

Owner approved. Applied `20261228134558`, post-install acceptance passed. See [archived verification](../applied_migrations/2026-12-28/reports/80_pos_collection_verification.md). Do not reapply. Production unchanged.
