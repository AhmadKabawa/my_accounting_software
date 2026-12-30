# Sales Portal — عقد دوال الباك (P0)

مسودة P0 بانتظار موافقة المالك · أساس `main` عند `571ad7c` · لا تغيير مطبّق على أي قاعدة.
المرجع: [الخطة](../briefs/sales-portal-00-index.md) (القسمان 6 و8). دوال الطلبات: [SALES_PORTAL_CONTRACT_CARTS.md](SALES_PORTAL_CONTRACT_CARTS.md). الأدلة: [تقرير P0](../briefs/sales-portal-P0-report.md).

## 1. قواعد مشتركة

- كل الدوال في `public` بـ `SECURITY DEFINER` و`SET search_path TO ''`، وEXECUTE لـ `authenticated` فقط (سحب من `anon`/`public`). لا وصول مباشر للجداول (RLS مغلق، بلا GRANT).
- الصلاحية تُفحص بـ `erp.require_perm(array[...])` (أي واحدة من القائمة تكفي). الفرع: `erp.can_access_branch(p_branch)` للقراءة و`(p_branch, true)` للكتابة. الفشل = `ERP16`.
- الأرقام والمبالغ **نصوص** (كعقد POS). الصفحات: `{items, total, has_more}`، `limit` الافتراضي 24 والأقصى 60.
- ممنوع في أي استجابة `portal_*`: أي حقل تكلفة أو هامش، و`quantity_on_hand` و`quantity_reserved` الخام، ومعرّفات المستودعات. اختبار حارس يمسح مفاتيح JSON بحثاً عن `cost|margin|reserved|on_hand`.
- `p_audience text default 'staff'` في دوال الكتالوج: `staff` أو `customer`. مع `customer` يطبّق الخادم `portal.customer_mode_price` و`portal.customer_mode_stock` فلا يصل رقم للجهاز في وضع العميل.
- الإعدادات تُقرأ **من صفوف نطاق BRANCH (ثم GLOBAL) مباشرة** وليس عبر `erp.get_setting`: مفاتيح `portal.*` ليست «policy keys» (عدا ما يطابق THRESHOLD)، فصف USER يكتبه المستخدم لنفسه كان سيتجاوز إعداد الفرع (D8).
- السعر: قائمة الفرع الافتراضية (D7) من `variant_prices` الحالية (`price_lists.is_default` الفعّالة وغير المدموجة؛ لا `erp.allowed_price_list_ids` لأنها تشترط `user_price_lists` للمستخدم، وP2 يثبّت المصدر)؛ لا خصم (D6). لا حجز (D4): التوفر = مجموع (`on_hand − reserved`) لمستودعات الفرع الفعّالة القابلة للبيع، لا ينزل عن صفر.

### كائن `stock`

| `mode` | الحقول | متى |
| --- | --- | --- |
| `exact` | `quantity` | `portal.stock_display = exact` ومستدعٍ staff |
| `level` | `level`: `available` / `low` / `out` | الإعداد `level`، أو العميل مع `customer_mode_stock = level` |
| `hidden` | لا شيء | الإعداد `hidden`، أو العميل مع `customer_mode_stock = hidden` |

`low` عندما `0 < available ≤ portal.low_stock_threshold`، و`out` عندما `available = 0`. في `level` و`hidden` لا يخرج أي رقم كمية من الخادم.

## 2. الأخطاء

صيغة `erp.raise_err`: SQLSTATE `ERPxx`، `HINT` = المفتاح، `DETAIL` = `reason=<REASON>` (قابل للقراءة آلياً من الفرونت).

| SQLSTATE / HINT | متى | `reason` |
| --- | --- | --- |
| `ERP16` / `PERMISSION_DENIED` | صلاحية أو وصول فرع غير متاح | — |
| `ERP22` / `INVALID_STATE` | قاعدة عمل أو حالة | القيم أدناه وفي ملف الطلبات |
| `ERP22` | منتج غير موجود أو غير منشور | `PRODUCT_NOT_FOUND` |
| `ERP22` | الفروع الأخرى معطلة في إعداد الفرع | `OTHER_BRANCHES_DISABLED` |
| `ERP22` | استعلام زبون أقصر من حرفين | `QUERY_TOO_SHORT` |
| `ERP22` | مفتاح إعداد غير معروف | `SETTINGS_UNKNOWN_KEY` |
| `ERP22` | قيمة إعداد خارج المدى | `SETTINGS_INVALID_VALUE` |
| `ERP22` | الإعدادات تغيّرت منذ آخر قراءة | `SETTINGS_CHANGED` |

## 3. دوال الكتالوج

### `portal_catalog_products(p_branch bigint, p_query jsonb default '{}', p_audience text default 'staff') → jsonb`

الصلاحية: `sales_portal.access`. المنشور فقط (`products.status = 'published'`) وأصناف فعّالة.
`p_query`: `q` (اسم/SKU/باركود)، `category_ids`، `brand_ids`، `color_ids`، `size_ids`، `gender_ids`، `age_group_ids`، `sport_ids`، `season_ids`، `price_min`، `price_max`، `only_available`، `sort` (`name` | `price_asc` | `price_desc` | `newest`)، `limit`، `offset`.
عنصر الاستجابة: `product_id`, `name`, `brand {id,name}`, `category_id`, `image_url`, `price {min,max,currency_id}` (أو `null` إذا أخفاه وضع العميل)، `colors [{product_color_id,name,hex}]`, `variant_count`, `single_variant_id`, `matched_variant_id`, `stock`.
`portal.show_unavailable = false` يستبعد المنتجات التي `level = out`.

### `portal_catalog_facets(p_branch bigint, p_query jsonb default '{}') → jsonb`

الصلاحية: `sales_portal.access`. المفاتيح: `categories` (مع `parent_id`)، `brands`، `colors`، `sizes`، `genders`، `age_groups`، `sports`، `seasons`، كلٌّ `[{id,name,count}]`، و`price {min,max,currency_id}`. العدّادات تراعي بقية الفلاتر الفعّالة وتقتصر على المنشور.

### `portal_product_details(p_branch bigint, p_product bigint, p_audience text default 'staff') → jsonb`

الصلاحية: `sales_portal.access`. إسقاط آمن للعميل. المفاتيح:

- `product`: `id`, `name`, `brand`, `model_code`, `description`, `seasons`, `sports`, `genders`, `age_groups`.
- `images [{url,alt,is_primary,product_color_id}]`, `colors [{product_color_id,name,hex,image_urls}]`, `sizes [{size_id,name,sort_order}]`.
- `variants [{variant_id,sku,product_color_id,size_id,barcode,price {amount,currency_id},stock}]`.
- `materials [{name,percentage}]`, `fabrics [{fabric_type_id,name,is_primary,notes}]`, `care [{name,icon,notes}]`, `price_list_id`, `other_branches_enabled`.
- `fabrics` من `product_fabrics` مع `fabric_types.name` (الأنواع الفعّالة فقط)، الأساسي أولاً ثم بالاسم.

بلا تكلفة ولا حالة أصالة ولا بلد منشأ. غير المنشور: `PRODUCT_NOT_FOUND`.

### `portal_scan(p_branch bigint, p_barcode text, p_audience text default 'staff') → jsonb`

الصلاحية: `sales_portal.access`. المدخل يُقصّ (`btrim`). المخرج `{found, product_id, variant_id, product_color_id, size_id, barcode}`. باركود مجهول أو صنف/منتج غير فعّال: `found = false` بلا خطأ.

### `portal_branch_stock(p_branch bigint, p_variant bigint) → jsonb`

الصلاحية: `sales_portal.other_branches` **و** `portal.other_branches = enabled` في `p_branch`. تتبع `portal.stock_display`: المخرج `{mode, branches [{branch_id,branch_name,stock}]}`، ومع `hidden` تكون `branches = []`. لا تستدعي `branch_stock_lookup` (تشترط `inventory.view_other_branches` وتعيد أرقاماً دقيقة دائماً)، بل استعلام مستقل.

### `portal_customer_search(p_branch bigint, p_query text, p_offset integer default 0) → jsonb`

الصلاحية: `sales_portal.order`. المخرج `{items [{customer_id,name,phone}], has_more}` (20 كحد أقصى). زبائن وأطراف فعّالون فقط، بلا أرصدة أو حد ائتمان أو قائمة أسعار. الإضافة السريعة تبقى `quick_add_customer` القائمة (تعمل بـ `parties.quick_add` وحدها، مُتحقَّق منه).

## 4. الإعدادات

### `portal_settings_get(p_branch bigint) → jsonb`

الصلاحية: `sales_portal.access`. المخرج `{branch_id, values, can_edit, updated_at}`. `values` يحمل المفاتيح بلا بادئة مع الافتراضيات المطبّقة:

| المفتاح (`portal.*`) | القيم | الافتراضي |
| --- | --- | --- |
| `stock_display` | `exact` / `level` / `hidden` | `exact` |
| `low_stock_threshold` | 0–1000 | `3` |
| `other_branches` | `true` / `false` | `true` |
| `show_unavailable` | `true` / `false` | `true` |
| `customer_mode_price` | `true` / `false` | `true` |
| `customer_mode_stock` | `level` / `hidden` | `level` |
| `order_expiry_hours` | 1–168 | `12` |

### `portal_settings_save(p_branch bigint, p_values jsonb, p_expected_updated_at timestamptz default null) → jsonb`

الصلاحية: `sales_portal.settings` مع `can_access_branch(p_branch, true)`. حفظ جزئي ذري لصفوف `BRANCH` فقط (لا `USER` ولا `GLOBAL`)، المخرج كـ `get`. لا حذف لإعدادات قائمة أخرى.
