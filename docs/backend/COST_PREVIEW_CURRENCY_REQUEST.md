# B-77 — معاينة أثر التكلفة بأي عملة

**الحالة:** منفَّذ على مشروع الاختبار + مختبَر SQL — غير متحقَّق REST/JWT · **الأولوية:** عالية

العقد النهائي: [B77_B78_CONTRACT](B77_B78_CONTRACT.md).

## المشكلة
`preview_cost_change(bigint[], numeric)` يقبل التكلفة بالعملة الأساسية فقط، بينما `set_variants_cost` يقبل أي عملة فعالة. لذلك أوقف التطبيق التنفيذ بغير العملة الأساسية.

## العقد المقترح
اسم مستقل لتجنب التباس الـ overload في PostgREST:

`preview_variants_cost(p_variant_ids bigint[], p_cost numeric, p_currency bigint)`

يعيد صفاً لكل متغير: `variant_id, quantity_on_hand, old_average_cost, new_average_cost, valuation_delta` (بالعملة الأساسية)، ومعها `base_currency_id, exchange_rate, rate_date`.

## الشروط
- نفس صلاحية التنفيذ `costs.manage`، ونفس التحقق (حتى 500، منتج واحد، عملة فعالة).
- نفس مصدر سعر الصرف والتقريب اللذين يستخدمهما `set_variant_cost`، حتى يطابق المعاين المرحّل.
- قراءة فقط (`stable`)، دون أي كتابة.
- الأخطاء: ERP16، ERP22، ERP15 عند غياب سعر الصرف، ERP08 عند إغلاق الفترة.

## القبول
- [x] لنفس المدخلات، `new_average_cost` و`valuation_delta` تطابق نتيجة `set_variants_cost` (اختبار rollback).
- [x] عملة بلا سعر صرف تعيد ERP15 ولا تعيد أرقاماً.
- [ ] اختبار REST/JWT بحساب دون `costs.manage` يُرفض (اختُبر في SQL فقط).
