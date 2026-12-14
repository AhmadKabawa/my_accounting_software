# قواعد التسعير v2 — عقد التنفيذ (الدفعة أ)

**الحالة:** تجريبية، وغير معتمدة للاستخدام الإنتاجي حتى مراجعة المالك.

## حدود التنفيذ

تشمل الدفعة أ طبقة بيانات القواعد، قائمة القواعد، محرر الرأس وأسطر القوائم والأهداف، ومدخل المنتج الانتقالي. لا تشمل السعر اليدوي للمتغيرات أو عرض سعر المنتج أو التنبيهات أو CRUD قوائم الأسعار. لا يوجد في Flutter اختيار قاعدة فائزة أو حساب سعر؛ الخادم هو المصدر الوحيد.

## عقد الشبكة

كل RPC أدناه يستدعى عبر POST /rest/v1/rpc/<name>، ولا توجد قراءة أو كتابة مباشرة إلى price_rules أو price_rule_lines.

| RPC | معاملات الطلب | النتيجة |
|---|---|---|
| list_pricing_rules | p_status? وp_price_list_id? وp_search? وp_limit وp_offset | صفوف الملخص، ومنها total_count وprice_list_ids وtargets_summary؛ يحافظ العميل على ترتيب الخادم |
| get_pricing_rule_detail | p_rule_id | {rule, lines, targets} |
| save_pricing_rule | p_rule JSONB | {rule, lines, targets}؛ يرسل المحرر lines وtargets دائماً |
| set_pricing_rule_status | p_rule_id وp_status | التفصيل |
| delete_pricing_rule | p_rule_id | {deleted, rule_id} |

قراءة قوائم الأسعار مسموحة من REST: is_active=true وmerged_into_id IS NULL فقط، مع currencies(code,symbol) لعرض «عملة العرض». لا تُحمّل القوائم المعطلة أو المدموجة إلى المحرر.

## نموذج البيانات

- PricingRule: الرأس مع قائمة PricingRuleLine[] وPricingRuleTarget[].
- PricingRuleSummary: صف القائمة، ويحتفظ بملخص الأهداف ومعرّفات قوائم الأسعار كما وردت من الخادم.
- PricingRuleLine: price_list_id وcalculation_method وpercentage وcost_basis وrounding_increment? وis_active.
- PricingRuleTarget: target_type وtarget_id؛ أنواع الهدف: product وcategory وtag وbrand وproduct_type.
- toSaveJson() يحذف code الفارغ ليولّده الخادم، ويضمّن مصفوفتَي lines وtargets دائماً لأن وجود كل مفتاح يستبدل المجموعة.

## قرارات الواجهة

1. pricing.manage للتعديل؛ costs.view للعرض فقط.
2. القاعدة الثابتة مقفلة؛ يمكن تعديل أسطرها وملاحظاتها فقط، ولا تظهر إجراءات حذف أو تعطيل.
3. القاعدة الجديدة تبدأ مسودة، ويمكن حفظ المسودة بلا أسطر أو أهداف.
4. القاعدة غير الثابتة الفعالة تتطلب هدفاً واحداً على الأقل وسطرًا فعالاً مكتملاً؛ margin أقل من 100.
5. الأهداف OR، والأكثر تخصيصاً يتقدم.
6. القسرية تسبق كل قاعدة أخرى، والأولوية الأصغر أقوى.
7. فشل ERP16 يعرض مفتاح صلاحية؛ ERP22 يحتفظ برسالة الخادم العربية لعرضها داخل المحرر دون إغلاقه.
8. شاشة القواعد تحمل شارة «تجريبي» حتى الاعتماد.

## الانتقال من المنتج

showPriceRuleEditor عند تمرير productId يعرض رسالة معلومات غير حاجبة ولا ينفذ كتابة قديمة. يحتفظ ملفا product_price_rule_editor_impl.dart وprice_rule_editor_launcher.dart بالمسار التوافقي. الاستكمال في TODO(pricing-v2-b).

## التحقق

أضيفت اختبارات JSON للنموذج، واختبارات Cubit للحفظ والتحقق وERP16/ERP22 والقاعدة الثابتة. لا تُعد نتائجها ناجحة إلا بعد تشغيل CI على فرع الميزة. لا يوجد تشغيل Flutter محلي.


## الدفعة ب — قرار valid_to

`valid_to` في عقد الخادم حصري. واجهة Flutter تعرض آخر يوم صالح: قبل الحفظ تضيف يوماً تقويمياً محلياً ثم تحوّل بداية ذلك اليوم إلى UTC؛ وعند القراءة تحوّل timestamp إلى local أولاً، تستخرج التاريخ المحلي، ثم تطرح يوماً. أضيف اختبار round-trip يمنع انزياح اليوم.
