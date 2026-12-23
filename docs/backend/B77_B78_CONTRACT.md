# عقد B-77 و B-78

**الحالة:** منفَّذ على مشروع الاختبار `mgtkjmkaydqrugvhplci` + مختبَر SQL مع rollback. غير متحقَّق REST/JWT. لم يُطبَّق على الإنتاج.
Migrations: `20261223215856 b77_preview_variants_cost`، `20261223215908 b78_get_product_variant_facts`.

الدالتان للقراءة فقط (`STABLE`). EXECUTE مسحوب من `public` و`anon` وممنوح لـ`authenticated` (ويبقى لـ`service_role` من المنح الافتراضية).

### B-77 — `preview_variants_cost`

`POST /rest/v1/rpc/preview_variants_cost` — `p_variant_ids bigint[]`، `p_cost numeric`، `p_currency bigint`. SECURITY DEFINER، يتطلب `costs.manage`.

| العمود | النوع | المعنى |
|---|---|---|
| `variant_id` | bigint | صف لكل متغير (المكرر يُدمج)، مرتب تصاعدياً |
| `quantity_on_hand` | numeric | مجموع الرصيد في كل المستودعات والفروع |
| `old_average_cost` | numeric أو null | بالعملة الأساسية؛ null إن لا تكلفة سابقة |
| `new_average_cost` | numeric | `round(p_cost × exchange_rate, 4)` |
| `valuation_delta` | numeric أو null | مجموع `round((new − old) × qty, 4)` لكل فرع على حدة (الأرصدة الموجبة)؛ null إن لا تكلفة سابقة (التنفيذ لا يرحّل قيداً) |
| `base_currency_id` | bigint | العملة الأساسية |
| `exchange_rate` | numeric | من `erp.resolve_rate`؛ 1 للعملة الأساسية |
| `rate_date` | timestamptz أو null | تاريخ السعر المستخدم؛ null للعملة الأساسية |

الأخطاء:

| الرمز | السبب |
|---|---|
| `ERP16` | بلا دخول أو بلا `costs.manage` |
| `ERP22` | قائمة فارغة أو null أو فيها null أو أكثر من 500؛ تكلفة null أو سالبة؛ متغير غير موجود أو من أكثر من منتج؛ عملة غير موجودة أو غير فعالة |
| `ERP08` | الفترة المحاسبية لتاريخ اليوم غير مفتوحة |
| `ERP15` | لا سعر صرف معتمد (للعملة المدخلة، أو لعملة التكلفة المخزنة)؛ لا تعود أي صفوف |

حدود: المعاينة لا تحجز السعر ولا الرصيد، فقد يختلف التنفيذ إن تغيّرا بينهما. لا تأخذ `p_reason` ولا تفحص تعيينات الحسابات المحاسبية، فقد يفشل التنفيذ بـ`ERP22` لأحدهما رغم نجاح المعاينة. `preview_cost_change` لم تتغير.

### B-78 — `get_product_variant_facts`

`POST /rest/v1/rpc/get_product_variant_facts` — `p_product bigint`، `p_branch bigint default null`، `p_price_list bigint default null`. SECURITY INVOKER (نفس نمط `get_product_rollups`).

| العمود | النوع | يظهر عندما |
|---|---|---|
| `variant_id` | bigint | دائماً (الفعال والموقوف) |
| `price` | numeric | `sales.view` أو `pricing.manage`، مع فرع (قائمته الافتراضية) أو قائمة صريحة مسموحة |
| `price_currency_id` | bigint | عندما `price` ليس null |
| `quantity` | numeric | `inventory.view` + فرع مقروء فيه مستودع فعال متاح |
| `unit_id` | bigint | نفس شرط `quantity` |
| `average_cost` | numeric | `costs.view` |
| `last_purchase_cost` | numeric | `costs.view` |
| `cost_currency_id` | bigint | `costs.view` |
| `is_active` | boolean | دائماً |

المحجوب أو غير المعروف `null` وليس صفراً. غياب صف الرصيد `quantity = null`. التكلفة بعملتها المخزنة دون تحويل.

الأخطاء:

| الرمز | السبب |
|---|---|
| `ERP16` | بلا دخول أو بلا أي صلاحية قراءة (نفس قائمة `get_product_rollups`)؛ فرع غير مسموح؛ قائمة أسعار صريحة غير مسموحة أو غير فعالة أو غير موجودة (لمن يملك صلاحية السعر) |
| `ERP22` | `p_product` null أو غير موجود |

ملاحظات:
- `is_active` إضافة على العقد المقترح: `get_product_rollups` تحسب الفعّال فقط، فرشّح `is_active = true` للمطابقة.
- القائمة الصريحة تعمل دون فرع. دون فرع ودون قائمة يكون السعر null.
- غياب سعر الصرف لسعر متغير يجعل `price` لذلك المتغير null دون إسقاط الطلب (لا يعود `ERP15`).
- من لا يملك صلاحية السعر يحصل على `price = null` حتى لو أرسل `p_price_list`.
