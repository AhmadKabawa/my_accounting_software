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

**الحالة: مطبّق جزئياً على مشروع الاختبار فقط.** الإصدار `20261212213318` طبّق تعريف `erp.product_attribute_value_guard` وحماية ملكية الخاصية/نوع المنتج. ملف 04 هنا يحتفظ بتعريف الحارس فقط ولا يعيد تعريف `public.save_product_definition`؛ نسخة B-57 المطبّقة أحدث، وإعادة تعريفها من هذه المسودة كانت ستلغي تعديلات الحفظ الذري الأحدث.

**غير مطبّق:** تنظيف قيم الخصائص القديمة تلقائياً عند تغيير نوع المنتج. هذا السلوك خارج نطاق التنفيذ الحالي، ولا تدّعي اختبارات 04 تغطيه. اختبارات الانحدار المتبقية أربع حالات: إسناد صحيح، رفض خاصية من نوع آخر، رفض نقل قيمة إلى منتج بنوع آخر، والسماح بتعديل قيمة legacy دون تغيير الخاصية.

## Migration 08 — Finance currencies and exchange rates

**الحالة: مطبّق على مشروع الاختبار `mgtkjmkaydqrugvhplci`** بالإصدار `20261212213308` (`finance_currency_country_and_latest_rates_view`).

يشمل `currencies.country_id` الاختياري وفهرسه وFK إلى `countries(id)`، والدالة `public.finance_currency_update_guard()` ومشغّل `trg_finance_currency_update_guard`، والعرض `public.v_latest_approved_exchange_rates` الذي يعيد أحدث سعر معتمد لكل زوج عملات مرتب.

## Migration 09 — PRICING default price list

**الحالة: مطبّق على مشروع الاختبار `mgtkjmkaydqrugvhplci`** بالإصدار `20261211230933` (`pricing_default_price_list`).

يتضمن الفهرس الجزئي `ux_price_lists_one_default`، وحارس تغييرات القائمة `erp.guard_price_list_update()` ومشغّليه، وRPC `public.set_default_price_list(bigint)` بصلاحية `pricing.manage`.

## Migration 10 — تبويب تسعير المنتج

الملفات:
- `10_pricing_product_tab.sql`
- `10_pricing_product_tab_tests.sql`

**الحالة: مطبّق على مشروع الاختبار `mgtkjmkaydqrugvhplci`** بالإصدار `20261211231811` (`pricing_product_tab`). نسخة SQL المرجعية في هذا المجلد تضبط التباس `variant_id` في `preview_cost_change`؛ تعديل الملف لا ينفّذ SQL.

توفر الدفعة:
- `get_product_pricing` لقراءة أسعار المتغيرات ومصدر السعر، مع حجب بيانات التكلفة والمخزون وتفاصيل القاعدة وفق الصلاحيات.
- `set_variants_price` و`clear_variants_price` لتعميم السعر اليدوي أو إزالته ضمن معاملة.
- `preview_cost_change` لمعاينة أثر تغيير التكلفة دون كتابة.

## Migration 11 — قواعد التسعير حسب المنتج

**الحالة: مطبّق على مشروع الاختبار `mgtkjmkaydqrugvhplci`** بالإصدارين `20261212213351` (`pricing_tab_rule_price`) و`20261212213411` (`pricing_tab_rule_price_return_type_fix`). عولج نوع الإرجاع في `get_product_applicable_rules` بإجبار الأنواع (`id/name/calculation_method/percentage/priority`) صراحةً، لتفادي الخطأ 42804 الناتج عن `varchar(150)` في `name`.

اختبارات 11 تُشغّل بعد 10 و11 على قاعدة اختبار معزولة، لكنها **لم تُشغّل ضمن هذه المهمة**. لا تُعد تشغيل ملفات SQL لمجرد وجودها في هذا المجلد.

## حدود التحقق لهذه الدفعة

- جميع الإصدارات المذكورة مطبّقة على مشروع الاختبار `mgtkjmkaydqrugvhplci` فقط؛ **الإنتاج لم يُمس**.
- لم يُتحقق من REST/PostgREST أو JWT عبر التطبيق، ولم يُنفّذ تحقق من التطبيق.
- اختبارات SQL الموجودة في ملفات `*_tests.sql` **لم تُشغّل ضمن هذه المهمة**.
- Migration 04 تعني تطبيق دالة الحماية فقط؛ تنظيف الخصائص عند تغيير نوع المنتج غير مطبّق.
