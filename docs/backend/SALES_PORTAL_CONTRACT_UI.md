# Sales Portal — ملحق العقد: طلبات الفرونت

يكمّل [العقد](SALES_PORTAL_CONTRACT.md) و[عقد الطلبات](SALES_PORTAL_CONTRACT_CARTS.md)، ويتقدّم عليهما عند التعارض.
المصدر: «طلبات للباك» في تقرير P0 للفرونت. لم تُنفَّذ الدوال بعد.

## تغييرات تؤثر على الفرونت

### S2 · `portal_product_details`
- `product.category {id,name}` أو `null`، و`product.brand {id,name}` أو `null`.
- `price` يكون `null` عند غياب السعر أو حجبه. `product_color_id` و`size_id` و`barcode` تكون `null` عند غيابها.
- كل صنف يحمل `selectable` (منطقي). مع `exact` أو `level`: `false` للنافد. مع `hidden`: `true` دائماً كي لا يتسرّب المخزون، ويظهر النقص كتحذير عند الإرسال.
- ترتيب ثابت: الألوان بالاسم ثم المعرّف، المقاسات `sort_order, size_id`، الأصناف (اللون، المقاس، `variant_id`). قائمة المنتجات تُنهي كل فرز بـ `product_id`.

### S1 وS7 · `portal_catalog_facets`
- التوقيع: `(p_branch, p_query, p_audience text default 'staff')`.
- المخرج يضيف `price_visible` و`availability_filter_enabled`.
- عند حجب السعر: `price = null`، ويتجاهل الخادم `price_min/price_max` ويحوّل فرز السعر إلى `name` (هنا وفي `portal_catalog_products`).
- عند `hidden`: يتجاهل الخادم `only_available` ولا يطبّق `show_unavailable`. العدّادات تعدّ منتجات لا كميات.

### S6 وS8 · الفهارس
- `p_query` في `portal_my_carts` و`portal_cart_inbox` يقبل `q` (رقم الطلب)، `sort` (`order_no` | `sent_at`)، `ascending`. الترتيب يُنهى بـ `uuid`.
- المخرج `{items,total,has_more}`، وفي الصندوق `sent_count` لكل طلبات SENT في الفرع دون تأثير البحث.
- عنصر `portal_my_carts` يضيف `currency_id`.

### S8 · استرداد طلب CLAIMED
- عنصر الصندوق يضيف `claimed_sale_uuid`، ويكون غير `null` للمستلِم نفسه فقط.
- بعد إعادة التشغيل يستدعي الفرونت `portal_claim_cart` بنفس الوردية وهذه القيمة. لا تُنشأ هوية بيع ثانية.
- حمولة الاستلام: `cart` يحمل `uuid, order_no, customer, note`.

### S4 وS5 · المصالحة
- `portal_my_carts` مع `uuid` و`include_items = true` يتجاهل `day` والحالة.
- نسخة الحفظ هي `updated_at`، وتُعاد كما وصلت في `p_expected_updated_at`.
- `quick_add_customer` القائمة تعيد `{customer_id, existing}`. `existing = true` يعني تطابق الهاتف، وقد يختلف الاسم المخزّن.

## 135 · عند تطبيق الترحيل

- السعر في العرض وعند الحفظ والمقارنة من erp.resolve_price_result بعملة القائمة وتقريب أربع خانات مثل POS. لا صلاحية إضافية ولا تغيير للسعر الملزم. تحفظ السلة لقطة آخر حفظ وتتجاهل سعر العميل. لا يعيد الإرسال تسعيرها. تعذر الصرف ERP15 يعيد سعراً فارغاً وNO_RATE عند المقارنة، وتعذر المقارنة يجعل price_changed فارغاً.
- يمنع SALE_STILL_LINKED التحرير والإرجاع وإغلاق الوردية مع مستند قائم غير ملغى. أكمل البيع أو سوّ المسودة عبر POS. لا تحذف التبويب عند الفشل. بعد فقد الرد أعد قراءة الصندوق وحالة الدفع قبل أي محاولة.
- هوية البيع لا يعاد استخدامها بعد فك الارتباط. SALE_KEY_INVALID يرفض الحفظ المتأخر أو الوردية أو الفرع المختلف. SALE_BUSY تنافس يستدعي إعادة القراءة. الأخطاء ERP22. لا تغيير لتواقيع RPC.
