# Sales Portal — عقد دوال الطلبات (P0)

تكملة [SALES_PORTAL_CONTRACT.md](SALES_PORTAL_CONTRACT.md) (القواعد المشتركة، `stock`، الأخطاء). مسودة P0 بانتظار موافقة المالك. تُنفَّذ في P4.

## 1. الجداول والحالات

`sales_carts` و`sales_cart_items` كما في القسم 8 من الخطة، بلا وصول مباشر. المعرّف الخارجي دائماً `uuid` (يولّده العميل، ويضمن عدم تكرار الإرسال).

| الانتقال | الدالة | من |
| --- | --- | --- |
| إنشاء/تعديل → OPEN | `portal_save_cart` | الموظف (صاحب الطلب) |
| OPEN أو RETURNED → SENT | `portal_send_cart` | الموظف |
| SENT → CLAIMED | `portal_claim_cart` | كاشير بوردية |
| CLAIMED → SENT | `portal_release_cart` + trigger | الكاشير / النظام |
| CLAIMED → RETURNED | `portal_return_cart` | الكاشير المستلِم |
| CLAIMED → CONVERTED | trigger على `sales` | النظام |
| OPEN/SENT/RETURNED → CANCELLED | `portal_cancel_cart` | الموظف أو المدير |
| SENT → EXPIRED | تلقائي كسول | النظام |

الانتهاء كسول: يُطبَّق عند استدعاء `portal_cart_inbox` أو `portal_my_carts` أو `portal_claim_cart` على الصفوف ذات `expires_at < now()` (لا يوجد جدولة في القاعدة).

## 2. كائن الطلب `cart`

`uuid`, `order_no` (عدد صحيح يومي لكل فرع، يُسند عند أول إرسال)، `status`, `branch_id`, `customer {customer_id,name,phone}` أو `null`, `note`, `return_reason`, `created_by_name`, `sent_at`, `expires_at`, `updated_at`, `currency_id`, `price_list_id`, `approx_total`, و`items [{variant_id, product_id, product_name, sku, color, size, image_url, quantity, seen_unit_price, note}]`.
`seen_unit_price` يحسبه الخادم من قائمة الفرع الافتراضية ويتجاهل أي سعر من العميل (D5)، وقد يكون `null` إذا لا سعر للصنف.

## 3. دوال الموظف (الصلاحية `sales_portal.order`)

### `portal_save_cart(p_branch bigint, p_uuid uuid, p_header jsonb, p_items jsonb, p_expected_updated_at timestamptz default null) → cart`

`p_header`: `customer_id?`, `note?`. `p_items`: `[{variant_id, quantity, note?}]`، استبدال كامل ذري (كـ `pos_save_draft`). الكمية > 0 وحتى 9999، وحتى 200 بند. يقبل التعديل فقط في OPEN وRETURNED وبصاحب الطلب (الرجوع من RETURNED إلى OPEN). `p_uuid` جديد ينشئ، ومعاد يحدّث.
`reason`: `CART_EMPTY`، `CART_NOT_EDITABLE`، `DUPLICATE_ITEM`، `VARIANT_NOT_SELLABLE`، `CUSTOMER_INVALID`، `QUANTITY_INVALID`، `CART_CHANGED`. طلب غيره ← `ERP16`.

### `portal_send_cart(p_uuid uuid) → jsonb`

المخرج `{cart, warnings}`. OPEN/RETURNED ← SENT، يضبط `sent_at` و`expires_at = now() + portal.order_expiry_hours`. التحذيرات لكل بند `{variant_id, type}` بـ `type`: `UNAVAILABLE` أو `INSUFFICIENT`، **بلا أرقام** (مراعاةً لـ `level`/`hidden`) وبلا منع (D4). إعادة الإرسال لطلب SENT أو CLAIMED أو CONVERTED تعيد الحالة الحالية بلا طلب ثانٍ. `reason`: `CART_EMPTY`، `CART_NOT_SENDABLE` (CANCELLED/EXPIRED).

### `portal_cancel_cart(p_uuid uuid, p_reason text default null) → cart`

الموظف على طلبه، أو من يملك `sales_portal.settings` على فرع الطلب. من OPEN وSENT وRETURNED. `reason`: `CART_CLAIMED` (يُفرَج أو يُعاد أولاً)، `CART_LOCKED` (CONVERTED)، `CART_NOT_CANCELLABLE`.

### `portal_my_carts(p_branch bigint, p_query jsonb default '{}') → jsonb`

طلباتي فقط (`created_by = auth.uid()`). `p_query`: `status[]`، `day` (افتراضي اليوم المحلي)، `uuid` مع `include_items = true` لطلب واحد كاملاً، `limit`، `offset`. المخرج `{items, total, has_more}`؛ عنصر القائمة: `uuid, order_no, status, customer_name, line_count, piece_count, approx_total, return_reason, sent_at, updated_at`.

## 4. دوال الكاشير

الصلاحية: `sales.create` **وفوقها وردية مفتوحة** للمستدعي (`pos_sessions.status` مفتوحة و`cashier_user_id = auth.uid()` وفرع نقطة البيع = فرع الطلب، عبر `erp.pos_require_session`). بدونها: `ERP22` / `NO_OPEN_SESSION`. لا تستدعي أي دالة منها `pos_save_draft` أو `pos_checkout`، ولا تعدّلهما.

### `portal_cart_inbox(p_branch bigint, p_session bigint, p_query jsonb default '{}') → jsonb`

طلبات SENT في الفرع، مع ما استلمه المستدعي (CLAIMED). `p_query`: `limit`, `offset`. عنصر: `uuid, order_no, status, created_by_name, customer_name, line_count, piece_count, sent_at, expires_at, claimed_by_me, price_changed, availability_warning`. في القائمة يُحسب `price_changed` مقابل قائمة الفرع الافتراضية بعملة الطلب (`null` إذا تعذر)، والحساب النهائي عند الاستلام بـ `p_list`. المخرج أيضاً `sent_count` للعدّاد. لا يرى طلبات فرع آخر.

### `portal_claim_cart(p_session bigint, p_uuid uuid, p_sale_uuid uuid, p_list bigint) → jsonb`

`p_sale_uuid` = `uuid` تبويب سلة الكاشير الجديد، و`p_list` = قائمة أسعار ذلك التبويب (يجب أن تكون مسموحة لنقطة البيع كما في `pos_catalog_lookup`، وإلا `ERP23` / `PRICE_LIST_NOT_ALLOWED`). قفل صف ثم تحديث مشروط `where status = 'SENT'`، فينجح كاشير واحد. المخرج `{cart, items}`، لكل بند:
`product_id`, `variant_id`, `quantity` (الكمية المطلوبة في الطلب، وليست رصيداً)، `seen_unit_price`, `seen_currency_id`, `price_changed`, `price_compare`, `availability_warning` (فحص مستودع نقطة البيع)، و`other_warehouse_has_stock` (منطقي، لتنبيه القسم 12 من الخطة).
**بلا أي رقم كمية مخزون.** إعادة الاستدعاء بنفس الوردية و`p_sale_uuid` تعيد الحمولة نفسها (مع إعادة حساب السعر). `reason`: `CART_NOT_FOUND`، `CART_ALREADY_CLAIMED`، `CART_NOT_CLAIMABLE`، `CART_EXPIRED`، `SALE_UUID_IN_USE`، `BRANCH_MISMATCH`.

**بناء `PosVariant` في الفرونت:** الاستلام لا يعيد بيانات الصنف أو الكمية المتاحة. الفرونت يستدعي `pos_catalog_lookup(p_session, p_list, p_query = '', p_barcode = false, p_available = false, p_product = <product_id>, p_offset, p_invoice_currency)` لكل `product_id` مميّز في البنود، ثم يطابق الصفوف بـ `variant_id`.

- `p_available = false` إلزامي: الافتراضي `true` يخفي الأصناف النافدة فيضيع بند مطلوب.
- الصفحات: الدالة تعيد 60 صفاً كحد أقصى مرتبة بـ `product_name, variant_id`. يكرّر الفرونت الاستدعاء بـ `p_offset += 60` حتى يعود أقل من 60 صفاً (حد `p_offset` الأقصى 10000) أو حتى يجد كل `variant_id` المطلوبة.
- بند لا يظهر في أي صفحة (صنف أو منتج أُلغي فعاليته بعد الإرسال) يُعرض غير قابل للإضافة مع تنبيه، ولا يُحذف صامتاً.
- `available` و`unit_price` يأتيان من `pos_catalog_lookup` (دالة الكاشير القائمة، بنفس الصلاحيات)؛ لا تخرج كميات من `portal_*`.

**حساب `price_changed`:** المقارنة دائماً **بعملة الطلب** (`cart.currency_id`)، بغض النظر عن عملة قائمة التبويب أو عملة الفاتورة. السعر الحالي = `resolve_price_detail(variant, p_list, عملة القائمة, now())`.

| `price_compare` | الشرط | `price_changed` |
| --- | --- | --- |
| `SAME_CURRENCY` | عملة القائمة = عملة الطلب | `round(current, 4) <> seen_unit_price` |
| `CONVERTED` | العملتان مختلفتان ويوجد سعر صرف | يُحوَّل `current` بـ `erp.fx_operational_conversion(عملة القائمة, عملة الطلب, now(), branch, 'PRICE')` ثم `erp.round_currency` ثم `round(.., 4)` (كما في `pos_catalog_lookup`)، ويُقارَن بـ `seen_unit_price` |
| `NO_RATE` | العملتان مختلفتان ولا يوجد سعر صرف | `null` |
| `NO_PRICE` | لا سعر حالي أو `seen_unit_price` فارغ | `null` |

`null` يعني «غير مُتحقَّق منه» ويظهر كتنبيه محايد وليس كتغيّر سعر. في `CONVERTED` قد ينتج التنبيه من حركة سعر الصرف وحدها، وهذا مقبول. المقارنة للتنبيه فقط، والسعر الملزم يحسبه `pos_save_draft` (D5).

### `portal_release_cart(p_session bigint, p_uuid uuid) → cart`

CLAIMED ← SENT، يمسح `claimed_*`. للمستلِم نفسه فقط (`CART_NOT_CLAIMED_BY_YOU`).

### `portal_return_cart(p_session bigint, p_uuid uuid, p_reason text) → cart`

CLAIMED ← RETURNED مع سبب إلزامي (1–300 حرف، `REASON_REQUIRED`). للمستلِم فقط. يظهر السبب في `return_reason` للموظف.

## 5. التحويل (trigger، P4، لا تعديل على دوال قائمة)

- AFTER على `sales`: `doc_status` يصبح `POSTED` و`uuid = claimed_sale_uuid` ← CONVERTED مع `sale_id`.
- حذف مسودة بنفس `uuid` أو إغلاق الوردية `claimed_session_id` قبل الدفع ← SENT ومسح `claimed_*`.
- الـ triggers `SECURITY DEFINER`، لا تُسقط ولا تُغيّر قيداً قائماً على `sales`.

## 6. ضمانات تُختبر (القسم 8 من الخطة)

- كاشيران يستلمان معاً: ينجح واحد (اختبار بجلستين).
- نفس `uuid` للإرسال لا ينشئ طلباً ثانياً، ولا يتكرر `order_no`.
- لا يرى المستخدم طلبات فرع لا يصل إليه.
- `level`/`hidden`: لا رقم كمية في أي استجابة `portal_*`، بما فيها الاستلام والتحذيرات.
- لا حقل تكلفة في أي استجابة.
