# B-78 — أرقام المتغيرات لمنتج واحد (مصفوفة اللون × المقاس)

**الحالة:** منفَّذ على مشروع الاختبار + مختبَر SQL — غير متحقَّق REST/JWT · **الأولوية:** عالية

العقد النهائي: [B77_B78_CONTRACT](B77_B78_CONTRACT.md).

## المشكلة
`get_product_context` يعيد SKU واللون والمقاس والحالة فقط، و`get_product_rollups` يعيد تجميعات بلا قيم لكل متغير. لا يمكن عرض السعر والكمية والتكلفة عند توسيع المنتج.

## العقد المقترح
`get_product_variant_facts(p_product bigint, p_branch bigint default null, p_price_list bigint default null)`

صف لكل متغير: `variant_id, price, price_currency_id, quantity, unit_id, average_cost, last_purchase_cost, cost_currency_id`.

## الشروط
- قراءة فقط. كل حقل محكوم بصلاحيته كما في B9: السعر `sales.view` أو `pricing.manage`، الكمية `inventory.view` لفرع مقروء، التكلفة `costs.view`.
- المحجوب أو غير المعروف يعود `null`، ولا يعود صفراً.
- نفس تعريف السعر الفعّال والرصيد المستخدمين في `get_product_rollups`.

## القبول
- [x] مجموع ومدى القيم يطابق `get_product_rollups` لنفس المنتج والفرع.
- [ ] اختبار REST/JWT لكل دور: لا تصل الحقول المحجوبة (اختُبر في SQL فقط).
