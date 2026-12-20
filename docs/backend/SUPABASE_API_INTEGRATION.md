# SUPABASE_API_INTEGRATION.md

# دليل تكامل واجهة API لتطبيق Flutter (Dio)

> **الغرض:** هذا الملف هو عقد التكامل بين تطبيق Flutter وقاعدة Supabase.
> يُرفق مع `DATA_MODEL.md` ولا يستبدله.
>
> **مصدر المعلومات:** فحص مباشر لمشروع Supabase
> `test vaude store with claude` (`mgtkjmkaydqrugvhplci`) وقراءة ملف
> `DATA_MODEL.md` المرفق. تاريخ آخر مطابقة للقاعدة: 2026-12-02؛ DEV-03 وB-57/B-60 موثقة في DATA_MODEL §16–§19. عقد B-57 ونتائج SQL موثقة أدناه، دون اختبار REST/JWT.
> تحديث جزئي 2026-12-19: A-76/B-75/B-73/B-71 مطبقة ومختبرة SQL مُحاكى، لا REST/JWT. راجع القسم الأخير و[سجل الدفعة المطبقة](applied_migrations/2026-12-19/README.md).
>
> **قاعدة مهمة:** لا تعتبر أي شيء موسوم بـ **\[قرار مطلوب\]** أو
> **\[تحقق مطلوب\]** عقداً نهائياً قبل إغلاقه.

------------------------------------------------------------------------

## 0. مفتاح قراءة هذا المستند

  -----------------------------------------------------------------------
  الوسم                               المعنى
  ----------------------------------- -----------------------------------
  **\[مؤكد من القاعدة\]**             تمت قراءته من PostgreSQL أو من
                                      إعدادات/كود مشروع Supabase المتصل

  **\[مؤكد من DATA_MODEL\]**          موثق في ملف `DATA_MODEL.md` المرفق،
                                      ومبني على قراءة القاعدة

  **\[مؤكد من كود Edge Function\]**   تمت مراجعة كود الدالة المنشورة
                                      نفسها

  **\[قاعدة Supabase قياسية\]**       نمط HTTP قياسي في
                                      Supabase/PostgREST/Storage/Auth

  **\[قرار مطلوب\]**                  على مالك المشروع/فريق backend تحديد
                                      السلوك قبل أن يعتمده Flutter

  **\[تحقق مطلوب\]**                  توجد معلومة لا يمكن حسمها من SQL
                                      وحده، أو يلزم اختبارها على Data API
                                      الفعلي
  -----------------------------------------------------------------------

------------------------------------------------------------------------

## 1. إعداد الاتصال العام

### 1.1 المشروع

  ---------------------------------------------------------------------------------------------
  الخاصية                             القيمة
  ----------------------------------- ---------------------------------------------------------
  Project name                        `test vaude store with claude`

  Project ref                         `mgtkjmkaydqrugvhplci`

  Project URL                         `https://mgtkjmkaydqrugvhplci.supabase.co`

  Region                              `ap-south-1`

  PostgreSQL                          17.11

  REST base URL                       `https://mgtkjmkaydqrugvhplci.supabase.co/rest/v1`

  Auth base URL                       `https://mgtkjmkaydqrugvhplci.supabase.co/auth/v1`

  Storage base URL                    `https://mgtkjmkaydqrugvhplci.supabase.co/storage/v1`

  Edge Functions base URL             `https://mgtkjmkaydqrugvhplci.supabase.co/functions/v1`
  ---------------------------------------------------------------------------------------------

**\[مؤكد من اتصال Supabase\]** المشروع كان بحالة `ACTIVE_HEALTHY` وقت
الفحص.

### 1.2 API Key

-   استخدم **Publishable key** في تطبيق Flutter.
-   قيمة المفتاح تُحقن في إعدادات البناء/البيئة ولا تُكتب داخل هذا المستند
    أو مستودع Git.
-   لا تستخدم `service_role` أو `sb_secret_...` في تطبيق الهاتف مطلقاً؛
    هذه مفاتيح خادمية تتجاوز RLS.
-   ظهر في المشروع أيضاً مفتاح `anon` قديم مفعّل للتوافق، لكن الاختيار
    الموصى به للتطبيق الجديد هو Publishable key.

``` text
SUPABASE_URL=https://mgtkjmkaydqrugvhplci.supabase.co
SUPABASE_PUBLISHABLE_KEY=<ضع المفتاح العام هنا في إعدادات البناء>
```

### 1.3 Headers الأساسية

كل طلب Data API/Storage/Functions يجب أن يحمل مفتاح المشروع في `apikey`.
عند تنفيذ عملية باسم مستخدم مسجل الدخول، يرسل التطبيق JWT الحالي في
`Authorization`.

``` http
apikey: <SUPABASE_PUBLISHABLE_KEY>
Authorization: Bearer <USER_ACCESS_TOKEN>
Accept: application/json
Content-Type: application/json
```

-   في طلبات ما قبل تسجيل الدخول، لا يوجد `USER_ACCESS_TOKEN` بعد؛
    استخدم المفتاح العام فقط وفق مسار Auth.
-   بعد تسجيل الدخول، لا تستبدل JWT المستخدم بالمفتاح العام في
    `Authorization`.
-   لا ترسل `service_role` إلى Flutter.
-   لا تسجل access token أو refresh token أو كلمات المرور في logs.

**\[قرار مطلوب\]** اعتماد آلية تخزين آمنة للجلسة على الجهاز، وسياسة
الخروج، والتعامل مع الأجهزة المشتركة.

------------------------------------------------------------------------

## 2. REST API -- الجداول والـ Views

### 2.1 كيف تتكون المسارات؟

**\[قاعدة Supabase قياسية\]** Supabase يولّد Data REST API من الجداول
والـ Views والدوال الموجودة في schema مكشوفة. المسار الأساسي:

``` text
GET    {SUPABASE_URL}/rest/v1/{table_or_view}
POST   {SUPABASE_URL}/rest/v1/{table}
PATCH  {SUPABASE_URL}/rest/v1/{table}?id=eq.{id}
DELETE {SUPABASE_URL}/rest/v1/{table}?id=eq.{id}
```

أمثلة على المشروع:

``` http
GET  /rest/v1/products?select=*
GET  /rest/v1/sales?select=*&id=eq.100
GET  /rest/v1/v_stock_available?select=*
POST /rest/v1/sales
PATCH /rest/v1/sales?id=eq.100
```

هذه أمثلة لمسارات مشتقة من أسماء كائنات القاعدة، وليست ضماناً بأن كل
عملية CRUD مسموحة. الامتيازات وRLS وقيود الجداول هي التي تحدد ما سينجح.

### 2.2 جداول public -- 121 جدولاً

**\[مؤكد من القاعدة وDATA_MODEL\]** أسماء الجداول التالية موجودة في
schema `public`:

``` text
age_groups
attributes
audit_logs
balance_adjustments
bank_accounts
banks
barcodes
branches
brands
care_instructions
cash_reconciliations
cashbox_accounts
cashboxes
categories
collections
color_images
colors
cost_adjustments
countries
currencies
customer_addresses
customers
discount_targets
discounts
display_preferences
document_sequences
employees
error_codes
exchange_rates
expense_categories
expenses
fabric_types
financial_accounts
financial_transactions
fiscal_periods
genders
gl_account_mappings
gl_accounts
inventory_balances
journal_entries
journal_entry_lines
materials
money_transfers
option_sets
options
owners
parties
party_ledger_entries
payment_allocations
payment_lines
payment_reasons
payments
permissions
pos_session_balances
pos_sessions
pos_terminal_price_lists
pos_terminals
price_lists
price_rules
product_age_groups
product_attribute_values
product_care_instructions
product_categories
product_collections
product_color_components
product_colors
product_fabrics
product_genders
product_images
product_materials
product_option_values
product_seasons
product_size_groups
product_sizes
product_sports
product_tags
product_type_attributes
product_type_care_instructions
product_type_option_sets
product_type_size_groups
product_types
product_variants
products
purchase_invoice_items
purchase_invoices
purchase_return_items
purchase_returns
role_permissions
roles
sale_items
sales
sales_return_items
sales_returns
seasons
settings
size_groups
size_ranges
size_systems
sizes
sports
stock_adjustment_items
stock_adjustments
stock_movements
stock_transfer_items
stock_transfers
supplier_notes
suppliers
sync_nodes
tags
tax_rates
units
user_branch_access
user_pos_terminals
user_price_lists
user_roles
users
variant_costs
variant_option_values
variant_prices
variant_reorder_levels
warehouses
```

**لا تعِد تعريف الأعمدة هنا:** أسماء الأعمدة وأنواعها وPK/FK والقيود
وسياسات RLS لكل جدول موثقة تفصيلياً في `DATA_MODEL.md`، القسم §8. يجب أن
يرجع مطور Flutter إليه عند إنشاء Models/DTOs.

### 2.3 Views — عقود القراءة (قائمة أساسية مع تحديث A-76)

**\[مؤكد من القاعدة وDATA_MODEL\]** كل Views التالية موجودة في `public`،
وتُستخدم للقراءة/الاستعلامات المجمعة بحسب صلاحياتها:

  View                              الغرض المختصر
  --------------------------------- --------------------------------------
  `v_account_balances`              أرصدة حسابات الدليل
  `v_financial_account_balances`    أرصدة الحسابات المالية وحركاتها
  `v_low_stock`                     الأصناف/المتغيرات تحت حد إعادة الطلب
  `v_open_documents`                الفواتير المرحلة غير المسددة بالكامل
  `v_party_balances`                أرصدة الأطراف حسب العملة ضمن نطاق RLS الحالي
  `v_party_balances_by_branch`      أرصدة الأطراف حسب العملة والفرع (A-76، INVOKER)
  `v_pos_session_summary`           ملخص جلسات نقاط البيع
  `v_product_attributes`            خصائص وخيارات المنتج
  `v_product_type_attribute_defs`   تعريفات خصائص نوع المنتج
  `v_purchase_items_costs`          تكاليف بنود الشراء
  `v_sale_items_costs`              تكاليف بنود البيع
  `v_sales_daily`                   ملخص المبيعات اليومي
  `v_stock_available`               المخزون المتاح والمحجوز والقادم
  `v_stock_in_transit`              البضاعة قيد النقل
  `v_stock_movements_costs`         تكلفة حركات المخزون
  `v_transfer_costs`                تكلفة التحويلات
  `v_transfer_discrepancies`        فروقات الاستلام في التحويلات
  `v_user_access`                   ملخص أدوار وفروع ومحطات المستخدم
  `v_variant_attributes`            خصائص متغيرات المنتج
  `v_color_usage`                   عدد المنتجات ومكونات الألوان (security_invoker)
  `v_variant_list_prices`           أسعار المتغيرات ضمن قوائم الأسعار

أمثلة:

``` http
GET /rest/v1/v_stock_available?select=*&warehouse_id=eq.1
GET /rest/v1/v_party_balances?select=*&party_id=eq.10
GET /rest/v1/v_party_balances_by_branch?select=*&party_id=eq.10
GET /rest/v1/v_open_documents?select=*&branch_id=eq.1
```

**تنبيه أمني مهم من DATA_MODEL:** أربع Views موسومة `barrier` دون
`security_invoker=true`: - `v_purchase_items_costs` -
`v_sale_items_costs` - `v_stock_movements_costs` - `v_transfer_costs`

هذه Views تعمل بصلاحيات المالك وتُقيّد داخلياً بصلاحية عرض التكلفة. لا تنشئ
لها استخداماً في الواجهة قبل اختبارها بحسابات وصلاحيات مختلفة ومراجعة
تحذيرات Supabase Security Advisor.

### 2.4 حدود الوصول الفعلية

**\[مؤكد من القاعدة\]** - RLS مفعّل على جميع جداول `public`. - هناك 460
سياسة RLS في `public`. - الجداول السبعة التي لا تملك سياسات كتابة هي:
`audit_logs`, `cost_adjustments`, `error_codes`,
`financial_transactions`, `inventory_balances`, `party_ledger_entries`,
`stock_movements`. هذه ليست جداول CRUD عادية؛ الكتابة تتم من خلال منطق
النظام/الدوال/Triggers. - `document_sequences` محمي بسياسة
`deny_direct_access`؛ لا يقرأه التطبيق ولا يكتب إليه مباشرة. - بيانات
المستندات مرتبطة بصلاحيات المستخدم والفروع/المستودعات، لذلك نجاح الطلب
يعتمد على JWT والصلاحيات ونطاق الفرع. - لا تفترض أن `SELECT` privilege
يعني أن كل الصفوف مرئية؛ RLS قد يرجع قائمة فارغة. - لا تفترض أن نجاح GET
يعني أن INSERT/UPDATE/DELETE مسموح.

**\[تحقق مطلوب\]** SQL grants وschema privileges تم فحصها، لكن قائمة
Data API Exposed Schemas النهائية إعداد لوحة تحكم مستقل. يجب التأكد من
أن `public` مكشوف في `Integrations → Data API` وأن `erp` غير مكشوف. لا
تضف `erp` إلى Exposed Schemas لتجاوز المشكلة.

------------------------------------------------------------------------

## 3. REST Query Syntax -- الفلاتر والفرز والصفحات

**\[قاعدة Supabase قياسية\]** معاملات PostgREST الشائعة:

  المطلوب         مثال
  --------------- ------------------------------------
  تحديد الأعمدة   `select=id,name,created_at`
  مساواة          `id=eq.10`
  عدم المساواة    `status=neq.DRAFT`
  أكبر/أصغر       `amount=gte.100` / `amount=lt.500`
  قائمة           `id=in.(1,2,3)`
  null            `deleted_at=is.null`
  بحث نصي         `name=ilike.*ali*`
  ترتيب           `order=created_at.desc`
  ترتيب متعدد     `order=status.asc,created_at.desc`
  عدد محدود       `limit=50`
  ترقيم بالمدى    Header: `Range: 0-49`
  العلاقات        `select=*,customers(name)`

مثال طلب Dio:

``` dart
final response = await dio.get(
  '/rest/v1/products',
  queryParameters: {
    'select': 'id,sku,name,is_active',
    'is_active': 'eq.true',
    'order': 'name.asc',
    'limit': 50,
  },
);
```

**قواعد تطبيقية:** 1. استخدم pagination في القوائم؛ لا تحمل كل البيانات
دفعة واحدة. 2. لا تستخدم `select=*` في الشاشات الإنتاجية دون حاجة؛ حدد
الأعمدة المطلوبة. 3. عند بناء filters ديناميكية، لا تسمح بإدخال اسم عمود
أو operator غير موثوق من المستخدم. 4. استخدم علاقات FK الموثقة في
`DATA_MODEL.md` لبناء nested select. 5. لا تعتمد على ترتيب الصفوف دون
`order`. 6. حد الصفوف الافتراضي في Supabase قد يكون 1000؛ يجب أن تكون
الصفحات أصغر ومحددة.

------------------------------------------------------------------------

## 4. RPC API -- دوال قاعدة البيانات العامة

### 4.1 صيغة الاستدعاء

**\[قاعدة Supabase قياسية\]** دوال PostgreSQL العامة المتاحة عبر Data
API تُستدعى هكذا:

``` http
POST {SUPABASE_URL}/rest/v1/rpc/{function_name}
Content-Type: application/json
apikey: <PUBLISHABLE_KEY>
Authorization: Bearer <USER_ACCESS_TOKEN>
```

-   جسم JSON يستخدم أسماء معاملات الدالة نفسها، مثل `p_sale_id`.
-   لا ترسل معاملات positional array؛ أرسل JSON object.
-   دوال `RETURNS TABLE` ترجع عادةً array من objects.
-   دوال `RETURNS jsonb` ترجع JSON.
-   دوال `RETURNS boolean/text/numeric/integer` ترجع قيمة scalar.
-   `RETURNS void` لا تملك payload أعمال مفيداً؛ تعامل مع نجاح HTTP وعدم
    وجود بيانات وفق استجابة PostgREST الفعلية.

### 4.2 قائمة دوال public التي وثّقها DATA_MODEL

**\[مؤكد من DATA_MODEL §10.1\]** الأسماء والتواقيع التالية مستخرجة من
القاعدة. كل هذه الدوال في `public` ومُنحت صلاحية EXECUTE لدور
`authenticated` وفق فحص الملف/القاعدة، ولا تمنح `anon` صلاحية الاستدعاء.

#### إحصاءات البيانات الأساسية (CAT-07)

| RPC | المعاملات | الإرجاع |
|---|---|---|
| `brand_stats` | لا شيء | `TABLE(total bigint, active bigint, inactive bigint, with_products bigint, without_products bigint, most_used_brand_id bigint, most_used_count bigint)` |
| `color_stats` | لا شيء | `TABLE(total bigint, active bigint, inactive bigint, used bigint, unused bigint)` |

**مؤكد من القاعدة:** الدالتان `SECURITY INVOKER`، وEXECUTE ممنوح لـ`authenticated` فقط (لا `anon`). لذلك تتأثر العدادات بصفوف RLS المرئية للمستدعي؛ لا تفترض أنها أعداد شاملة قبل التحقق بحسابات القراءة المحدودة.

#### الهوية والوصول

  -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  RPC                          المعاملات                                                                                                                                                                                                          الإرجاع
  ---------------------------- ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ -----------------------
  `get_my_access`              لا شيء                                                                                                                                                                                                             `jsonb`

  `my_has_permission`          `p_code text`                                                                                                                                                                                                      `boolean`

  `complete_password_change`   لا شيء                                                                                                                                                                                                             `void`

  `admin_provision_user`       `p_user_id uuid, p_username text, p_full_name text, p_role_codes text[], p_branch_ids bigint[], p_can_operate boolean, p_email text, p_phone text, p_job_title text, p_home_branch_id bigint, p_party_id bigint`   `jsonb`

  `admin_provision_user`       `p_user_id uuid, p_username text, p_full_name text, p_role_codes text[], p_branches jsonb, p_email text, p_phone text, p_job_title text, p_home_branch_id bigint, p_party_id bigint`                               `jsonb`
  (overload)                                                                                                                                                                                                                                      
  -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

**تفصيل AUTH-02 — تغيير كلمة المرور الإجباري**

- مصدر العلامة: `public.users.must_change_password` (boolean)، ولا تدخل ضمن عقد `get_my_access()`.
- قراءة العلامة للمستخدم الحالي: `GET /rest/v1/users?select=must_change_password&id=eq.<auth.uid>` مع JWT المستخدم. RLS يسمح بقراءة صفه، ويجب أن يعيد صفاً واحداً وحقل boolean.
- لا يحدّث Flutter العمود مباشرة؛ سياسة RLS للكتابة على `users` تتطلب صلاحية إدارية.
- بعد تحديث Auth عبر `PUT /auth/v1/user` بجسم `{"password":"<new-password>"}`، يستدعي العميل `POST /rest/v1/rpc/complete_password_change` بجسم `{}`.
- **فُحص تعريف RPC المنشور مباشرةً:** لا معاملات، `RETURNS void`، تتحقق من `auth.uid()` ثم تحدث صف `public.users` الذي يطابق المستخدم الحالي فقط. التنفيذ ممنوح لـ `authenticated` وليس `anon`.
- لا يُعتبر التغيير مكتملاً في العميل قبل نجاح RPC؛ بعده يعاد تحميل `get_my_access()`.

**تنبيه overload:** توجد نسختان من `admin_provision_user`. لا تستخدم RPC
هذه مباشرة من Flutter في مسار إنشاء المستخدم؛ استخدم Edge Function
`provision-user` الموثقة في §6.

#### ترحيل المستندات

  -----------------------------------------------------------------------------------------------------------------------------------------------
  RPC                            المعاملات                                                                                الإرجاع
  ------------------------------ ---------------------------------------------------------------------------------------- -----------------------
  `post_sale`                    `p_sale_id bigint`                                                                       `jsonb`

  `post_sales_return`            `p_return_id bigint`                                                                     `jsonb`

  `post_purchase_invoice`        `p_invoice_id bigint`                                                                    `jsonb`

  `post_purchase_return`         `p_return_id bigint`                                                                     `jsonb`

  `post_payment`                 `p_payment_id bigint`                                                                    `jsonb`

  `post_expense`                 `p_expense_id bigint`                                                                    `jsonb`

  `post_money_transfer`          `p_transfer_id bigint`                                                                   `jsonb`

  `post_balance_adjustment`      `p_adjustment_id bigint`                                                                 `jsonb`

  `post_cash_reconciliation`     `p_recon_id bigint`                                                                      `jsonb`

  `post_stock_adjustment`        `p_adjustment_id bigint`                                                                 `jsonb`

  `post_opening_cash`            `p_financial_account bigint, p_amount numeric, p_date timestamptz, p_notes text`         `jsonb`

  `post_opening_party_balance`   `p_party bigint, p_kind text, p_currency bigint, p_amount numeric, p_date timestamptz`   `jsonb`

  `post_opening_stock`           `p_warehouse bigint, p_date timestamptz, p_items jsonb`                                  `jsonb`

  `opening_readiness`            لا شيء                                                                                   `jsonb`
  -----------------------------------------------------------------------------------------------------------------------------------------------

#### عكس المستندات

  -------------------------------------------------------------------------------------------------
  RPC                             المعاملات                                 الإرجاع
  ------------------------------- ----------------------------------------- -----------------------
  `reverse_payment`               `p_payment_id bigint, p_reason text`      `jsonb`

  `reverse_expense`               `p_expense_id bigint, p_reason text`      `jsonb`

  `reverse_balance_adjustment`    `p_adjustment_id bigint, p_reason text`   `jsonb`

  `reverse_money_transfer`        `p_transfer_id bigint, p_reason text`     `jsonb`

  `reverse_cash_reconciliation`   `p_id bigint, p_reason text`              `jsonb`

  `reverse_stock_adjustment`      `p_adjustment_id bigint, p_reason text`   `jsonb`

  `reverse_journal_entry`         `p_journal_id bigint, p_reason text`      `jsonb`
  -------------------------------------------------------------------------------------------------

#### السلف

  -----------------------------------------------------------------------------------------------------------------------------------
  RPC                           المعاملات                                                                     الإرجاع
  ----------------------------- ----------------------------------------------------------------------------- -----------------------
  `apply_advance`               `p_party_id bigint, p_currency_id bigint, p_allocations jsonb, p_date date`   `jsonb`

  `list_party_advances`         `p_party_id bigint, p_currency_id bigint`                                     TABLE

  `get_party_advance_balance`   `p_party_id bigint, p_currency_id bigint`                                     TABLE
  -----------------------------------------------------------------------------------------------------------------------------------

`apply_advance` عقده التفصيلي موثق من DATA_MODEL: - للزبون:
`p_allocations = [{"sale_id": 123, "amount": 50}]` - للمورد:
`p_allocations = [{"purchase_invoice_id": 456, "amount": 50}]` - لا تخلط
`sale_id` و`purchase_invoice_id` في نفس الطلب. - السلف تُستهلك من الأقدم
إلى الأحدث ضمن الطرف والعملة. - الإرجاع يحتوي `payment_id`,
`payment_number`, `party_id`, `currency_id`, `applied`,
`remaining_advance_balance`. - الأخطاء المحتملة المذكورة: ERP16, ERP22,
ERP18, ERP10, ERP08/ERP13.

مثال:

``` http
POST /rest/v1/rpc/apply_advance
```

``` json
{
  "p_party_id": 25,
  "p_currency_id": 1,
  "p_allocations": [
    { "sale_id": 123, "amount": 50.00 }
  ],
  "p_date": "2026-11-15"
}
```

**\[قرار/اختبار مطلوب\]** المثال يوضح شكل المعاملات المستخرج من التوثيق،
لكن يجب اختبار response الفعلي في بيئة التطوير قبل كتابة DTO نهائي.

#### المصروفات

  -----------------------------------------------------------------------------------------
  RPC                          المعاملات                            الإرجاع
  ---------------------------- ------------------------------------ -----------------------
  `attach_expense_receipt`     `p_expense_id bigint, p_path text`   `jsonb`

  `list_expenses_for_review`   `p_branch_id bigint`                 TABLE

  `mark_expense_reviewed`      `p_expense_id bigint, p_note text`   `jsonb`
  -----------------------------------------------------------------------------------------

#### التحويلات والمخزون

  ---------------------------------------------------------------------------------------------
  RPC                     المعاملات                                     الإرجاع
  ----------------------- --------------------------------------------- -----------------------
  `approve_transfer`      `p_transfer_id bigint`                        `jsonb`

  `ship_transfer`         `p_transfer_id bigint, p_items jsonb`         `jsonb`

  `receive_transfer`      `p_transfer_id bigint, p_items jsonb`         `jsonb`

  `cancel_transfer`       `p_transfer_id bigint`                        `jsonb`

  `branch_stock_lookup`   `p_variant bigint, p_current_branch bigint`   TABLE
  ---------------------------------------------------------------------------------------------

#### التسعير والتكلفة

  --------------------------------------------------------------------------------------------------------------------------------------------------------------
  RPC                           المعاملات                                                                                                الإرجاع
  ----------------------------- -------------------------------------------------------------------------------------------------------- -----------------------
  `resolve_price`               `p_variant bigint, p_price_list bigint, p_display_currency bigint, p_at timestamptz`                     TABLE

  `resolve_cost`                `p_variant bigint, p_at timestamptz`                                                                     `numeric`

  `get_allowed_price_lists`     `p_branch bigint, p_terminal bigint, p_customer bigint`                                                  TABLE

  `get_draft_price_warnings`    `p_sale_id bigint`                                                                                       TABLE

  `refresh_draft_line_prices`   `p_sale_id bigint, p_line_ids bigint[]`                                                                  `jsonb`

  `set_discount_cap`            `p_branch bigint, p_percent numeric`                                                                     `jsonb`

  `set_model_cost`              `p_product bigint, p_cost numeric, p_currency bigint, p_reason text`                                     `integer`

  `set_model_price`             `p_product bigint, p_price_list bigint, p_amount numeric, p_currency bigint, p_valid_from timestamptz`   `integer`

  `set_variant_cost`            `p_variant bigint, p_cost numeric, p_currency bigint, p_reason text`                                     `numeric`
  --------------------------------------------------------------------------------------------------------------------------------------------------------------

#### الكتالوج والصور والأطراف

  --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  RPC                           المعاملات                                                                                                                  الإرجاع
  ----------------------------- -------------------------------------------------------------------------------------------------------------------------- -----------------------
  `attach_product_image`        `p_product_id bigint, p_path text, p_image_type text, p_alt_text text, p_is_primary boolean, p_sort_order integer`         `jsonb`

  `delete_product_image`        `p_image_id bigint`                                                                                                        `jsonb`

  `attach_color_image`          `p_product_color_id bigint, p_path text, p_image_type text, p_alt_text text, p_is_primary boolean, p_sort_order integer`   `jsonb`

  `delete_color_image`          `p_image_id bigint`                                                                                                        `jsonb`

  `assign_internal_barcode`     `p_variant bigint`                                                                                                         `text`

  `generate_internal_barcode`   لا شيء                                                                                                                     `text`

  `product_missing_required`    `p_product bigint`                                                                                                         TABLE

  `quick_add_customer`          `p_name text, p_phone text, p_whatsapp text`                                                                               `jsonb`

  `save_party_role`             `p_party_id bigint, p_party jsonb, p_role text, p_role_id bigint, p_role_data jsonb, p_addresses jsonb DEFAULT NULL`     `jsonb`

  `generate_fiscal_year`        `p_year integer`                                                                                                           `jsonb`
  --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

> ملاحظة: التواقيع أعلاه تعرض أسماء المعاملات وأنواعها. بعض المعاملات
> لها DEFAULT في PostgreSQL؛ يمكن عادةً حذف المعامل الاختياري من JSON عند
> الاستدعاء. راجع `DATA_MODEL.md` §10.1 للتفاصيل الدقيقة للـ defaults
> ووصف صلاحيات كل دالة.

### 4.3 ما الذي لا يعنيه وجود RPC؟

لا تستدعِ دوال schema `erp` مباشرة. **\[مؤكد من القاعدة\]** - schema
`erp` ليست جزءاً من واجهة التطبيق المقصودة. - `anon` لا يملك `USAGE` على
schema `erp`. - لا تُنشئ Flutter RPC باسم `erp.some_function`. - دوال
`erp` هي منطق داخلي تستخدمه دوال `public` وTriggers.

### 4.4 أمثلة Dio لاستدعاء RPC

``` dart
Future<dynamic> callRpc(
  String functionName,
  Map<String, dynamic> params,
) async {
  final response = await dio.post(
    '/rest/v1/rpc/$functionName',
    data: params,
  );
  return response.data;
}

// مثال:
final result = await callRpc(
  'post_sale',
  {'p_sale_id': 123},
);
```

**\[قرار مطلوب\]** اعتمد allow-list بأسماء RPC المسموحة في طبقة
Repository/Service بدلاً من السماح باستدعاء اسم دالة عشوائي.

------------------------------------------------------------------------

## 5. Auth API -- تسجيل الدخول والجلسات

### 5.1 ما هو مؤكد من المشروع؟

-   جدول `public.users.id` مرتبط بـ `auth.users.id`.
-   Edge Function `provision-user` تنشئ حساب Auth ببريد داخلي بالشكل:
    `username@store.local`
-   كود الدالة يضع `email_confirm: true`، ويخزن `username` في
    `user_metadata`.
-   كود الدالة يطلب تغيير كلمة المرور بعد الإنشاء
    (`must_change_password: true`).
-   توجد RPC باسم `get_my_access`, `my_has_permission`,
    `complete_password_change`.

### 5.2 نقاط Auth القياسية

المسارات القياسية (تُستخدم وفق إعدادات Auth ونسخة API):

``` text
POST /auth/v1/token?grant_type=password
POST /auth/v1/token?grant_type=refresh_token
POST /auth/v1/logout
GET  /auth/v1/user
```

تسجيل الدخول بكلمة مرور يعيد session تتضمن access token وrefresh token.
استخدم access token في `Authorization: Bearer ...` لبقية API.

### 5.3 قرار مهم: تسجيل الدخول باسم المستخدم

**\[قرار مطلوب قبل برمجة شاشة الدخول\]** - لا توجد في المعلومات التي
فُحصت Edge Function مخصصة لتسجيل الدخول باسم username. - Supabase Auth
password flow يتعامل مع email/phone؛ بينما إنشاء المستخدم الحالي يحوّل
username إلى `username@store.local`. - يجب تحديد هل Flutter سيحوّل
username إلى البريد الداخلي بهذه القاعدة قبل طلب Auth، أم ستُنشأ Edge
Function مخصصة لتسجيل الدخول بالاسم. - لا تفترض أن حقل `users.email` هو
بريد Auth الداخلي؛ كود provision-user ينشئ البريد الداخلي ويحتفظ ببيانات
المستخدم في جدول `users`.

**\[قرار مطلوب\]** تحديد سلوك المستخدم الذي لديه
`must_change_password=true`: منع بقية الشاشات حتى تغيير كلمة المرور، ثم
استدعاء `complete_password_change`، ثم إعادة تحميل `get_my_access`.

### 5.4 Dio وJWT

-   عند تسجيل الدخول، احفظ session بطريقة آمنة.
-   حدّث Authorization header عند تغير access token.
-   عند 401، جرّب refresh وفق آلية واحدة متزامنة؛ لا تنفذ refresh متوازياً
    لكل طلب.
-   إذا فشل refresh، امسح الجلسة واطلب تسجيل الدخول من جديد.
-   لا تكرر تلقائياً POST ترحيل/عكس المستندات بعد 401 أو timeout دون
    التحقق من حالة المستند أولاً؛ فقد تكون العملية تمت في الخادم ولم يصل
    الرد.

------------------------------------------------------------------------

## 6. Edge Functions API

**\[مؤكد من اتصال Supabase وفحص كود الدوال\]** توجد 3 دوال منشورة، وكلها
`verify_jwt=true` وقت الفحص.

Base URL:

``` text
{SUPABASE_URL}/functions/v1
```

### 6.1 `provision-user`

``` http
POST /functions/v1/provision-user
Authorization: Bearer <USER_ACCESS_TOKEN>
apikey: <PUBLISHABLE_KEY>
Content-Type: application/json
```

تتطلب صلاحية `users.manage`، وتتحقق من صلاحية المتصل قبل إنشاء المستخدم.

Request body المدعوم في الكود:

``` json
{
  "username": "cashier01",
  "temp_password": "temporary-password",
  "full_name": "Cashier One",
  "role_codes": ["CASHIER"],
  "branches": [
    {
      "branch_id": 1,
      "can_view": true,
      "can_operate": true
    }
  ],
  "email": "cashier@example.com",
  "phone": "000000000",
  "job_title": "Cashier",
  "home_branch_id": 1,
  "party_id": null
}
```

التوافق القديم للفروع مدعوم أيضاً:

``` json
{
  "branch_ids": [1],
  "can_operate": true
}
```

قواعد تحقق صريحة من الكود: - username من 3 إلى 32 حرفاً، أحرف إنجليزية
صغيرة/أرقام/`.`/`_`/`-`، ويبدأ بحرف أو رقم. - كلمة المرور المؤقتة 8 أحرف
على الأقل. - يلزم `full_name` إذا لم يُمرر `party_id`. - يلزم دور واحد
على الأقل في `role_codes`. - منح `SUPER_ADMIN` يتطلب أن يكون المتصل
Super Admin. - غير Super Admin يحتاج فرعاً واحداً على الأقل وفق RPC.

Response success (المضمون المؤكد من الكود؛ قد يحتوي أيضاً حقولاً إضافية من
RPC):

``` json
{
  "ok": true,
  "username": "cashier01",
  "internal_email": "cashier01@store.local",
  "must_change_password": true
}
```

أخطاء HTTP التي يخرجها الكود: - `401 UNAUTHENTICATED` -
`403 PERMISSION_DENIED` - `400 BAD_REQUEST` - `400 BAD_USERNAME` -
`400 WEAK_PASSWORD` - `409 USERNAME_TAKEN` - `400 AUTH_CREATE_FAILED` -
`400 PROVISION_FAILED` - `405 METHOD_NOT_ALLOWED`

### 6.2 `reset-password`

``` http
POST /functions/v1/reset-password
Authorization: Bearer <USER_ACCESS_TOKEN>
apikey: <PUBLISHABLE_KEY>
Content-Type: application/json
```

تتطلب صلاحية `users.manage`.

Request:

``` json
{
  "user_id": "00000000-0000-0000-0000-000000000000",
  "temp_password": "temporary-password"
}
```

قواعد الكود: - `user_id` يجب أن يكون UUID صالحاً. - كلمة المرور 8 أحرف
على الأقل. - لا يمكن إعادة تعيين كلمة مرور مستخدم `SUPER_ADMIN` إلا من
Super Admin. - بعد التغيير يضبط `must_change_password=true` ويعيد
`failed_login_attempts=0` و`locked_until=null`.

Success response:

``` json
{
  "ok": true,
  "user_id": "00000000-0000-0000-0000-000000000000",
  "must_change_password": true
}
```

أخطاء HTTP من الكود: - `401 UNAUTHENTICATED` - `403 PERMISSION_DENIED` -
`400 BAD_REQUEST` - `400 WEAK_PASSWORD` - `404 NOT_FOUND` -
`400 AUTH_UPDATE_FAILED` - `500 FLAG_UPDATE_FAILED` -
`405 METHOD_NOT_ALLOWED`

### 6.3 `quick-service`

``` http
POST /functions/v1/quick-service
Authorization: Bearer <USER_ACCESS_TOKEN>
apikey: <PUBLISHABLE_KEY>
Content-Type: application/json
```

الكود الحالي يستقبل:

``` json
{ "name": "World" }
```

ويرجع رسالة Hello. لا ينفذ منطق ERP ولا يتصل بجداول النظام.

**\[قرار مطلوب\]** هذه الدالة تبدو قالباً تجريبياً وليست جزءاً من وظائف
ERP؛ إما حذفها أو تعريف الغرض منها قبل استخدامها.

------------------------------------------------------------------------

## 7. Storage API -- رفع وتنزيل الملفات

### 7.1 Buckets الموجودة

**\[مؤكد من قاعدة Storage\]**

  Bucket                 Public   الحجم الأقصى أنواع الملفات
  -------------------- -------- -------------- -----------------
  `product-images`          نعم           5 MB JPEG, PNG, WebP
  `expense-receipts`         لا           5 MB JPEG, PNG, WebP

### 7.2 مسارات Storage

``` text
POST   /storage/v1/object/{bucket}/{path}
GET    /storage/v1/object/public/{bucket}/{path}
DELETE /storage/v1/object/{bucket}/{path}
```

-   صور المنتجات: bucket `product-images` عام.
-   إيصالات المصروفات: bucket `expense-receipts` خاص.
-   المسار الموثق لإيصال المصروف: `<branch_id>/<file>`.
-   دالة `attach_expense_receipt` تربط المسار بمصروف موجود وتتحقق من
    الملف/المسار وفق منطق القاعدة.

مثال رفع ملف (الـ path مثال شكلي، لا يعتبر naming policy معتمدة للصور):

``` http
POST /storage/v1/object/product-images/products/123/front.webp
apikey: <PUBLISHABLE_KEY>
Authorization: Bearer <USER_ACCESS_TOKEN>
Content-Type: image/webp
```

مثال مسار إيصال:

``` text
expense-receipts/1/expense-123-receipt.webp
```

**\[استخدام حالي\]** شعارات الماركات (CAT-07) تُرفع إلى `product-images/brands/<طابع>-<عشوائي>.<ext>` ويُخزَّن الرابط العام في `brands.logo`. **مؤكد من القاعدة بعد CAT-07:** سياسة `masterdata_images_insert` تسمح بـINSERT فقط في المجلدات `brands/`, `categories/`, `collections/` داخل `product-images` للمستخدم `authenticated` ذي `masterdata.manage`؛ ولا تمنح هذه السياسة صلاحيات `catalog.manage` أو الكتابة في بقية المجلدات. لا يزال اختبار الرفع بحسابات مخصصة مطلوباً قبل إغلاق التحقق التشغيلي.

**\[قرار مطلوب\]** اعتماد naming convention موحد لصور المنتجات والألوان،
بما في ذلك هل المسار يتضمن product_id أو color_id أو variant_id، وكيفية
تسمية الملفات والإصدارات.

### 7.3 الوصول إلى الملفات

-   `product-images` عام: يمكن بناء Public URL للعرض بعد رفع الملف.
-   `expense-receipts` خاص: استخدم authenticated download أو signed URL
    قصير العمر؛ لا تجعل bucket عاماً.
-   صلاحيات Storage لا تغني عن صلاحيات صفوف ERP.
-   سياسات Storage في القاعدة: 9 سياسات، كلها لدور `authenticated`.
-   سياسات `product-images`: القراءة على bucket؛ سياسات `product_images_insert` / `product_images_update` / `product_images_delete` تتطلب `catalog.manage`، مع استثناء INSERT المحدود `masterdata_images_insert` للمجلدات `brands`, `categories`, `collections` ويتطلب `masterdata.manage`.
-   سياسات `expense-receipts`: القراءة تتطلب صلاحية مالية مناسبة ونطاق
    فرع، والكتابة تتطلب `finance.expenses` مع صلاحية تشغيل على الفرع.
-   upsert/استبدال الملف يحتاج مراعاة امتيازات INSERT + SELECT + UPDATE
    في Storage.

**\[تحقق مطلوب — لم يُنفَّذ بعد\]** اختبار upload/download/signed URL بحساب مستخدم محدود الصلاحية، بما فيه حساب يملك `masterdata.manage` دون `catalog.manage` وحساب لا يملك `masterdata.manage`؛ يجب أن ينجح الأول في المجلدات الثلاثة المحددة ويُرفض الثاني.

------------------------------------------------------------------------

## 8. Error Handling -- معالجة الأخطاء

### 8.1 أخطاء HTTP وPostgREST

يجب أن يتعامل Dio مع: - `400`: بيانات غير صالحة، constraint، أو خطأ
تحقق. - `401`: جلسة/Token غير صالح أو مفقود. - `403`: صلاحية/Grant/RLS
أو منع من Edge Function. - `404`: مورد غير موجود أو مسار غير صحيح. -
`409`: تعارض، مثل username مستخدم أو unique constraint. - `429`: تجاوز
rate limit إن فُعّل. - `5xx`: خطأ خادم أو قاعدة/شبكة وسيطة.

شكل خطأ PostgREST الشائع:

``` json
{
  "code": "P0001",
  "details": null,
  "hint": null,
  "message": "Error message"
}
```

هذا شكل توضيحي شائع وليس ضماناً أن كل دوال ERP تعيد نفس `code`.

### 8.2 رموز ERP

**\[مؤكد من DATA_MODEL §5\]** يوجد جدول `error_codes` يحوي 33 رمزاً (فحص 2026-12-19). يجب
على Flutter الاحتفاظ بـ: - `code` كمعرّف ثابت للمنطق. - `key` كمفتاح
ترجمة/رسالة. - `description_ar` كرسالة عربية افتراضية.

لا تعتمد على تحليل نص `message` لاتخاذ قرار برمجي؛ اعتمد على `code` أو
`key` عندما يكونان متاحين.

أمثلة رموز موثقة: - `ERP01`: مستند مرحّل/ملغى محمي من التعديل والحذف. -
`ERP02`: انتقال حالة غير مسموح. - `ERP03`: تعديل بنود مستند أب مقفل. -
`ERP16`: صلاحية غير كافية. - `ERP22`: حالة/مدخل غير صالح وفق سياق
العملية.

- `ERP33` (`PARTY_VERSION_CONFLICT`): الطرف أو دوره تغير، أعد تحميل النسختين قبل الحفظ مجدداً. أضف ar/en ومفتاح ErpErrorKeys. ERP02 يشمل منذ B-71 التغيير المباشر للحالة حتى من SUPER_ADMIN.

### 8.3 رموز قيود CAT-07

- `23514` عند تحديث `categories.parent_id` إذا كان النقل ينشئ دورة: تعامل معه كرفض دورة. لا تعتمد على اسم القيد وحده لأن PostgREST قد لا يعيده دائماً.
- `23503` عند حذف تصنيف أو ماركة قد يعني أن السجل مستخدم كهدف خصم أو مرتبطاً عبر FK؛ افحص `details` والجسم الفعلي إذا احتاجت الواجهة إلى التمييز.
- لا تربط المنطق باسم constraint وحده؛ احتفظ بـSQLSTATE و`details` و`message` للتشخيص، مع عدم تحليل نص `message` كمعرّف ثابت.

### 8.4 ما يحتاج توحيداً

**\[قرار مطلوب\]** 1. اعتماد DTO موحد لأخطاء التطبيق: `httpStatus`,
`code`, `key`, `message`, `details`. 2. توحيد تحويل أخطاء PostgREST إلى
رسائل عربية. 3. تحديد الأخطاء التي تسمح بإعادة المحاولة والأخطاء التي لا
تسمح. 4. عدم إعادة تنفيذ عمليات الترحيل والعكس تلقائياً بعد timeout؛
استعلم عن المستند أولاً.

### 8.5 CAT-02 — الحفظ الذري لتعريف المنتج (B-42)

**الحالة:** مطبَّق على مشروع الاختبار `mgtkjmkaydqrugvhplci` بتاريخ 2026-11-30، ومختبَر على مستوى SQL بدور `authenticated`؛ **غير متحقَّق عبر REST/JWT**. لا تعتبره تكاملاً جاهزاً للإنتاج قبل اختبار RPC بهوية JWT حقيقية، بما في ذلك رفض ERP16 لمستخدم لا يملك `catalog.manage`.

- **المسار:** `POST /rest/v1/rpc/save_product_definition`.
- **التوقيع:** `public.save_product_definition(p_product_id bigint, p_expected_updated_at timestamptz, p_payload jsonb) → jsonb`.
- **الأمان:** `SECURITY INVOKER`، و`search_path=public, pg_temp`، وEXECUTE لـ`authenticated` و`service_role`؛ لا `anon`. الدالة تستدعي `erp.require_perm(['catalog.manage'])`، لذلك تطبق RLS وصلاحية المستدعي.
- **التزامن:** أرسل `p_expected_updated_at` كما استُلم من الخادم، دون إعادة تنسيق أو توليد قيمة جديدة. يقارن الخادم الطرفين بدقة الميلي ثانية لمواءمة Flutter Web/JavaScript. غياب الرمز أو اختلافه يرفع ERP30 `PRODUCT_VERSION_CONFLICT`.
- **حمولة `p_payload` (كل قسم اختياري؛ القسم المرسل = الحالة المرغوبة الكاملة لذلك القسم):**

```json
{
  "header": {
    "name": "اسم المنتج",
    "slug": "product-slug",
    "product_type_id": 1,
    "brand_id": null,
    "origin_country_id": null,
    "authenticity_status": "unknown",
    "description": null,
    "model_code": null
  },
  "categories": [{"category_id": 1, "is_primary": true}],
  "genders": [1],
  "size_groups": [{"size_group_id": 1, "is_default": true, "sort_order": 0}],
  "sizes": [{"size_id": 1, "is_additional": false, "sort_order": 0}],
  "colors": [{
    "temp_id": "new-color-1",
    "name": "أحمر/أسود",
    "sort_order": 0,
    "components": [
      {"color_id": 1, "part_name": null, "percentage": 60, "is_primary": true, "sort_order": 0},
      {"color_id": 2, "part_name": null, "percentage": 40, "is_primary": false, "sort_order": 1}
    ]
  }],
  "descriptive": {
    "sports": [1],
    "age_groups": [1],
    "seasons": [1],
    "collections": [1],
    "tags": [1],
    "materials": [{"material_id": 1, "percentage": 100, "is_primary": true}],
    "fabrics": [{"fabric_type_id": 1, "is_primary": true, "notes": null}],
    "care_instructions": [{"care_instruction_id": 1, "sort_order": 0, "notes": null}]
  },
  "attributes": [{"attribute_id": 1, "value_text": "قيمة"}],
  "option_values": [{"option_set_id": 1, "option_id": 1, "sort_order": 0}]
}
```

الأقسام العليا المسموحة حصراً: `header`, `categories`, `genders`, `size_groups`, `sizes`, `colors`, `descriptive`, `attributes`, `option_values`. مفاتيح الرأس المسموحة: `name`, `slug`, `product_type_id`, `brand_id`, `origin_country_id`, `authenticity_status`, `description`, `model_code`. **لا ترسل `header.status` أو `header.variant_key`**، ولا ترسل أقساماً/مفاتيح غير موثقة؛ تُرفض الأقسام العليا غير المعروفة وحقلا status/variant_key بـERP22. الألوان الجديدة تُعرّف بـ`temp_id` ويعيد الخادم خريطة `color_id_map` لربط المعرفات المؤقتة بالمعرفات المنشأة.

- **الاستجابة:** `{product_id, updated_at, color_id_map, applied}`. يعيد `updated_at` الجديد، وخريطة الألوان الجديدة، وأسماء الأقسام التي طُبّقت.
- **الأخطاء:** ERP16 للصلاحية؛ ERP22 للحمولة/الملكية غير الصالحة؛ ERP30 لتعارض النسخة؛ وتمرير 23505/23503/23514 وERP27/ERP28 من القيود وTriggers كما هي.
- **قيود التزامن:** الرمز يغطي رأس المنتج وما يمر عبر هذه RPC فقط؛ تعديل جداول الأبناء مباشرة لا يحدّث `products.updated_at`. تبديل اسمي لونين داخل حمولة واحدة قد يصطدم مؤقتاً بـUNIQUE ويعيد 23505.
- **الاختبارات المتاحة:** 03 الأصلي وصل إلى T4 ثم فشل بسبب توقيت CONSTRAINT TRIGGER المؤجل؛ 03b اجتاز T1/T2/T2b/T8/T9/T3/T4/T5/T6/T6b/T7 على SQL. لا توجد أدلة REST/JWT بعد، و`descriptive.materials=[]` لم تُختبر عملياً.

### 8.6 CAT-02 — الحفظ الذري الكامل (B-57)

**الحالة:** مطبق على مشروع الاختبار بتاريخ 2026-12-02 ومختبر SQL؛ REST/JWT غير متحقق. B-42 في §8.5 يبقى متاحاً كما هو للتوافق، لكن CAT-02 تستخدم B-57 حصراً.

- **المسار:** `POST /rest/v1/rpc/save_product_definition_full`.
- **التوقيع:** `public.save_product_definition_full(p_product_id bigint, p_expected_updated_at timestamptz, p_payload jsonb) → jsonb`.
- **الأمان:** SECURITY INVOKER؛ `erp.require_perm(['catalog.manage'])`؛ EXECUTE لـauthenticated وservice_role وليس anon.
- **الأقسام العليا:** أقسام B-42 التسعة إضافة إلى `variants, barcodes, product_images, color_images`. لا ترسل `header.status` أو `header.variant_key`.
- **الذرية:** كل تغييرات قاعدة البيانات للأقسام المرسلة تنفذ ضمن استدعاء RPC واحد؛ فشل أي قسم يعيد جميع تغييرات DB. optimistic concurrency يستخدم `products.updated_at` وERP30 بدقة الميلي ثانية.
- **دلالات الإرسال:** أقسام B-42 تمثل الحالة الكاملة للقسم المرسل. `variants` و`barcodes` upsert للصفوف المحددة ولا يحذف الغياب منها. المتغير/الباركود يوقف عبر `is_active=false`. صور المنتج/اللون تحذف metadata فقط بعنصر صريح `delete=true`.
- **توليد الداخلي:** عنصر barcode جديد يمكن أن يرسل `generate_internal=true`, `source='internal'` دون `id/barcode`. يولد B-57 الرمز داخل المعاملة باستخدام `assign_internal_barcode` ويعيد `generated_barcode_map` مع `barcode_id_map`.
- **الصور وStorage:** ارفع الملف أولاً إلى bucket `product-images` بمسار products/<product_id>/<uuid>.<ext> أو colors/<product_color_id>/<uuid>.<ext>. يتحقق RPC من وجود الملف والمسار. بعد نجاح RPC فقط، احذف المسارات المعادة في `storage_cleanup_paths`; إذا فشل RPC نظف الملفات الجديدة التي رفعتها هذه المحاولة. Storage upload/delete ليسا جزءاً من معاملة PostgreSQL.
- **الاستجابة:** `product_id, updated_at, color_id_map, variant_id_map, barcode_id_map, generated_barcode_map, product_image_id_map, color_image_id_map, applied, storage_cleanup_paths`.
- **مهم:** لا تستخدم CAT-02 direct table DML ولا `attach_product_image/attach_color_image/delete_product_image/delete_color_image` أثناء تحرير صفحة التفاصيل؛ استخدم RPC واحداً للحفظ.
- **اختبارات SQL:** rollback عند فشل SKU وصورة Storage، ERP30، خرائط IDs، generated internal barcode، applied، واختبارات B-60. REST/JWT لم يُختبر بعد.

------------------------------------------------------------------------

## 9. Dio -- الهيكل المقترح في Flutter

هذا تنظيم مقترح وليس كوداً موجوداً في قاعدة البيانات:

``` text
lib/
  core/
    network/
      dio_client.dart
      auth_interceptor.dart
      api_exception.dart
      api_result.dart
  data/
    datasources/
      remote/
        rest_data_source.dart
        rpc_data_source.dart
        storage_data_source.dart
        edge_functions_data_source.dart
    models/
    repositories/
  features/
    ...
```

### 9.1 إعداد Dio الأساسي

``` dart
final dio = Dio(
  BaseOptions(
    baseUrl: 'https://mgtkjmkaydqrugvhplci.supabase.co',
    connectTimeout: const Duration(seconds: 20),
    receiveTimeout: const Duration(seconds: 30),
    sendTimeout: const Duration(seconds: 30),
    headers: {
      'apikey': supabasePublishableKey,
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    },
  ),
);
```

### 9.2 إضافة JWT

``` dart
dio.interceptors.add(
  InterceptorsWrapper(
    onRequest: (options, handler) {
      final token = sessionStore.accessToken;
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      handler.next(options);
    },
  ),
);
```

`sessionStore` هنا مسؤولية تطبيق Flutter ويجب تحديده مع فريق التطبيق. لا
تضع token ثابتاً في الكود.

### 9.3 قراءة جدول

``` dart
final response = await dio.get(
  '/rest/v1/branches',
  queryParameters: {
    'select': 'id,code,name,is_active',
    'order': 'name.asc',
  },
);
```

### 9.4 إنشاء سجل

``` dart
final response = await dio.post(
  '/rest/v1/<table_name>',
  data: {
    // الحقول المسموح بها لهذا الجدول
  },
  options: Options(
    headers: {
      'Prefer': 'return=representation',
    },
  ),
);
```

### 9.5 تحديث سجل

``` dart
final response = await dio.patch(
  '/rest/v1/<table_name>',
  queryParameters: {'id': 'eq.123'},
  data: {
    // الحقول المطلوب تحديثها
  },
  options: Options(
    headers: {
      'Prefer': 'return=representation',
    },
  ),
);
```

لا تنفذ PATCH دون filter محدد، ولا تحاول تعديل مستند POSTED مباشرة.

### 9.6 حذف سجل

``` dart
final response = await dio.delete(
  '/rest/v1/<table_name>',
  queryParameters: {'id': 'eq.123'},
);
```

الحذف ليس مسموحاً لكل الجداول أو الحالات. المستندات المرحلة تُعكس بدلاً من
حذفها.

### 9.7 RPC

``` dart
final response = await dio.post(
  '/rest/v1/rpc/post_sale',
  data: {'p_sale_id': 123},
);
```

### 9.8 Edge Function

``` dart
final response = await dio.post(
  '/functions/v1/provision-user',
  data: {
    'username': 'cashier01',
    'temp_password': 'temporary-password',
    'full_name': 'Cashier One',
    'role_codes': ['CASHIER'],
    'branches': [
      {
        'branch_id': 1,
        'can_view': true,
        'can_operate': true,
      }
    ],
  },
);
```

------------------------------------------------------------------------

## 10. ما يجب أن يلتزم به مطور Flutter

1.  استخدام `DATA_MODEL.md` كمرجع نهائي للأعمدة والعلاقات والقيود
    والحالات وسياسات RLS.
2.  استخدام هذا الملف كمرجع لمسارات API وأنواع الاتصال وتواقيع RPC
    وStorage وEdge Functions.
3.  عدم الكتابة مباشرة في جداول الدفاتر append-only أو الجداول التي تدار
    عبر RPC/Triggers.
4.  عدم تغيير حالة المستند إلى `POSTED` عبر PATCH؛ استخدم `post_*`.
5.  عدم حذف مستند مرحّل؛ استخدم `reverse_*` حيث توجد دالة عكس.
6.  عدم استدعاء schema `erp` مباشرة.
7.  إرسال JWT المستخدم في Authorization بعد تسجيل الدخول.
8.  عدم وضع service role/secret key في Flutter.
9.  تطبيق pagination وطلب الأعمدة المطلوبة فقط.
10. التعامل مع RLS كجزء من عقد API، لا كخطأ عارض.
11. عدم افتراض أن كل جدول يسمح بـ CRUD.
12. عدم إعادة محاولة ترحيل/عكس مستند تلقائياً بعد timeout.
13. اختبار كل Repository بحسابات ذات صلاحيات مختلفة وفروع مختلفة.
14. تحديث Models عند تغير `DATA_MODEL.md` أو migrations.

------------------------------------------------------------------------

## 11. قرارات/تحققات لازمة لإغلاق عقد API

> **سجل البنود الموحّد:** [`docs/OPEN_DECISIONS.md`](../OPEN_DECISIONS.md). يبقى هذا القسم للتفصيل التاريخي؛ لا تُضف فيه بنداً جديداً.


الحالة بعد مراجعة 2026-11-16 (القرارات في `docs/product/scenarios/A4_decisions_log.md`):

| # | الموضوع | الحالة | المرجع أو المطلوب |
|---|---|---|---|
| 1 | Exposed schemas في Data API | **[تحقق مطلوب]** | التأكد من أن `public` مكشوف و`erp` غير مكشوف، قبل أي إدخال بيانات حقيقية |
| 2 | تسجيل الدخول بـ username | **محلول جزئياً** | قرار-37 وقرار-66: `username@<نطاق dart-define>`، وبريد كامل إن أُدخل؛ بريد `admin` في Auth حقيقي، فيُثبَّت بتجربة دخول فعلية في AUTH-01 |
| 3 | تغيير كلمة المرور الأولى | **محلول** | قرار-37: `must_change_password` و`complete_password_change()` قبل اختيار الفرع |
| 4 | DTOs لردود RPC | **جزئي** | `get_my_access` موثقة في `GET_MY_ACCESS.md`؛ بقية الدوال تُوثَّق عند أول استعمال في شاشتها |
| 5 | أخطاء PostgreSQL/ERP | **محلول بالقرار** | قرار-76: الرمز `ERPnn` ← AppKey بنصين. التنفيذ يتطلب أن يحمل `ApiException` الحقلين `code` و`details` (انظر `V1_SCOPE.md`)؛ تُؤخذ عينات حقيقية عند التنفيذ |
| 6 | Pagination | **محلول** | قرار-75: 10/25/50/100 والافتراضي 25 |
| 7 | Storage paths للصور | **محلول** | قرار-73: `products/<id>/<uuid>.<ext>` و`colors/<id>/<uuid>.<ext>`؛ `validate_image_path` تشترط وجود الملف في `product-images` ولا تفرض نمطاً |
| 8 | استبدال وحذف الصور/الإيصالات | **جزئي** | حذف صورة المنتج يحذف الصف والملف (معيار قبول S55)؛ استبدال إيصال المصروف يترك الملف القديم (DATA_MODEL §13، مقبول مؤقتاً) |
| 9 | `quick-service` | **قرار الحذف متخذ** | يُنفَّذ ضمن قائمة التشغيل قبل الإطلاق |
| 10 | Realtime | **v2** | لا بث في v1؛ لا تفترض أنه مفعل |
| 11 | سياسة إعادة المحاولة | **محلول** | `ARCHITECTURE_RULES §6`: GET فقط تلقائياً؛ الترحيل والعكس لا يُعادان، ويُستعلم عن المستند أولاً (القسم 8.3) |
| 12 | API contract آلي | **v2** | استخراج OpenAPI ومقارنته عند استقرار الواجهات |

### ما لم يتم ادعاء توثيقه هنا

-   لم يتم اختراع request/response JSON لكل واحدة من 57 RPC؛ التواقيع
    معروفة من القاعدة، لكن لا يتوفر عقد JSON مفصل لكل دالة في
    DATA_MODEL.
-   لم يتم اعتبار كل الجداول قابلة للكتابة لمجرد وجودها.
-   لم يتم اعتبار إعداد Exposed Schemas مؤكداً من SQL وحده.
-   لم يتم تضمين أي service role أو secret key.
-   لم يتم افتراض تفعيل Realtime أو سياسات rate limiting.
-   لم يتم اعتبار `quick-service` وظيفة ERP فعلية.

------------------------------------------------------------------------

## 12. مراجع Supabase الرسمية

-   [Data REST API](https://supabase.com/docs/guides/api)
-   [Creating API
    Routes](https://supabase.com/docs/guides/api/creating-routes)
-   [Securing your
    API](https://supabase.com/docs/guides/api/securing-your-api)
-   [Flutter
    initialization](https://supabase.com/docs/reference/dart/initializing)
-   [Flutter API
    reference](https://supabase.com/docs/reference/dart/introduction)
-   [Auth sessions](https://supabase.com/docs/guides/auth/sessions)
-   [Storage
    uploads](https://supabase.com/docs/guides/storage/uploads/standard-uploads)
-   [Edge Functions](https://supabase.com/docs/guides/functions)

------------------------------------------------------------------------

## 13. علاقة هذا الملف بـ DATA_MODEL.md

  -----------------------------------------------------------------------
  الوثيقة                             مسؤوليتها
  ----------------------------------- -----------------------------------
  `DATA_MODEL.md`                     ماذا يوجد داخل قاعدة البيانات:
                                      الجداول، الأعمدة، العلاقات، القيود،
                                      RLS، Triggers، الدوال، Views

  `SUPABASE_API_INTEGRATION.md`       كيف يتصل Flutter بهذه القاعدة: Base
                                      URLs، REST، RPC، Auth، Storage،
                                      Edge Functions، Dio، الأخطاء،
                                      القرارات المفتوحة
  -----------------------------------------------------------------------

**طريقة الاستخدام:** أرفق الملفين معاً عند تسليم العمل لمطور Flutter أو
لمساعد برمجي. لا تدمجهما؛ لكل ملف مسؤولية مختلفة، وتحديث أحدهما لا يلغي
الآخر.


## تحديث مطابقة القاعدة وعقود CAT-02 — 2026-12-02

### عقود API الجديدة/المحدثة

- barcodes: `source` يميز factory/internal ولا يحل محل `barcode_type`. قراءة/مسح barcode يتم بمطابقة `barcodes.barcode` دون تمييز source. مولد الداخلي `assign_internal_barcode(p_variant)` يتطلب catalog.manage. symbology المقبولة: EAN13/EAN8/UPC/UPCE/CODE128/CODE39/ITF14.
- usage: `GET /v_tag_usage?tag_id=in.(...)` و`GET /v_sport_usage?sport_id=in.(...)`؛ قراءة authenticated وRLS. لا يثبت ذلك سلوك API/JWT بعد.
- صور المنتج/اللون: ارفع الملف أولاً إلى bucket `product-images` ثم attach. المسارات المقبولة `products/<product_id>/<uuid>.<ext>` و`colors/<product_color_id>/<uuid>.<ext>` والامتدادات jpg/jpeg/png/webp؛ مخالفة المسار/الامتداد ERP22 مع details path. validate_image_path يفحص سلامة المسار ووجود الملف.
- ERP01: مستند مُرحَّل/معكوس/ملغى لا يعدّل أو يحذف.

### create_product_draft — REST contract (لم يُختبر REST/JWT)
`public.create_product_draft(p_header jsonb, p_categories jsonb default '[]', p_gender_ids bigint[] default '{}', p_copy_size_groups boolean default true, p_copy_sizes boolean default false) returns jsonb` — SECURITY INVOKER، authenticated، catalog.manage، ذرية.
- الرأس: name, slug, product_type_id, brand_id, origin_country_id, authenticity_status, description, model_code فقط؛ الاسم/المعرف/النوع إلزامية. مفتاح زائد ERP22؛ status ERP29.
- categories [{category_id,is_primary}] وprimary واحد كحد أقصى؛ genders معرفات.
- نسخ size groups العامة والجنس المطابق المختار؛ matching gender قبل العام، ثم sort_order/id. نسخ المقاسات النشطة غير الإضافية فقط عندما p_copy_sizes=true (false افتراضي).
- JSON: product_id,slug,updated_at,categories,genders,size_groups,sizes؛ updated_at رمز التزامن الأول لـsave_product_definition.
- 23505 slug دون partial rows؛ Flutter مسؤول عن suffix retry. الأخطاء ERP16/22/29 و23503/23505.
- اختبار SQL مع rollback أثبت النجاح (draft + مجموعتان + 6 مقاسات) و23505 وERP29 وERP22 و23503 بلا بقايا وERP16 بلا permission. لا إثبات REST/JWT.

### Views التكلفة — قرار أمني
تبقى الأربع SECURITY DEFINER مع COMMENTS التوثيقية: حجب column-level للتكلفة عن authenticated في الجداول الأصلية واشتراط costs.view ونطاق branch/warehouse في views. لا تحويل security_invoker. اختبارات JWT متبقية.


## تحديث API — CAT-02/Backend (2026-12-02)

### باركود المصنع والداخلي
- العمود `barcodes.source`: `factory` (افتراضي) أو `internal`؛ لا يحل محل `barcode_type`.
- قراءة/مسح الرمز: البحث عن قيمة `barcodes.barcode` دون فلترة `source`؛ كلا المصدرين يفتحان المتغير المرتبط. قيمة barcode فريدة على مستوى النظام.
- توليد الداخلي: `POST /rest/v1/rpc/assign_internal_barcode` مع body `{"p_variant": <variant_id>}`. يتطلب `catalog.manage`؛ يعيد الرمز الداخلي الفعّال أو يولد EAN13 ضمن النطاق الداخلي يبدأ بـ2.
- أنواع الترميز المقبولة: EAN13, EAN8, UPC, UPCE, CODE128, CODE39, ITF14. GS1 دراسة فقط؛ لا يفرض GTIN على الرمز الداخلي.
- ACL المقروء للدالة: authenticated وservice_role؛ لا anon. لا تدّعِ أن REST/JWT اختُبر.

### usage للـTags/Sports
- `GET /rest/v1/v_tag_usage?tag_id=in.(...)`
- `GET /rest/v1/v_sport_usage?sport_id=in.(...)`
- العرضان security_invoker ويعدّان المنتجات المميزة مع احترام RLS. قراءة authenticated متاحة؛ سلوك API/JWT لم يُختبر.
- **فرق ACL:** المنح الحالية لـauthenticated تشمل DML أيضاً، رغم أن العرضين غير قابلين للتحديث (`pg_relation_is_updatable=0)). هذا يحتاج ضبط grants منفصل؛ لا يوثق SELECT-only على أنه واقع حالي.

### صور المنتج واللون
- ارفع الملف أولاً إلى Storage bucket `product-images`، ثم استدعِ `attach_product_image` أو `attach_color_image`.
- مسار المنتج: `products/<product_id>/<uuid>.<ext>`; مسار اللون: `colors/<product_color_id>/<uuid>.<ext>`.
- UUID يولده Flutter؛ الامتدادات المقبولة jpg/jpeg/png/webp فقط. أي مسار/معرّف/امتداد مخالف يرفع ERP22 مع `details='path=...'`.
- `validate_image_path` تتحقق من سلامة المسار ووجود الملف في bucket فقط؛ attach يتحقق أيضاً من نمط المسار وارتباطه بالكيان.
- B-39 تنفيذ جزئي: اختبارات API المطلوبة (ملف غير موجود، امتداد خاطئ، معرّف غير مطابق، فشل attach بعد الرفع) ما زالت مفتوحة؛ تنظيف الملفات اليتيمة B-04 مؤجل.

### create_product_draft — W2
- endpoint: `POST /rest/v1/rpc/create_product_draft`.
- body:
```json
{
  "p_header": {
    "name": "اسم المنتج",
    "slug": "brand-model-xxxxxx",
    "product_type_id": 1
  },
  "p_categories": [{"category_id": 1, "is_primary": true}],
  "p_gender_ids": [1],
  "p_copy_size_groups": true,
  "p_copy_sizes": false
}
```
- الحقول الاختيارية في الرأس: brand_id, origin_country_id, authenticity_status, description, model_code. لا ترسل status. مفاتيح الرأس المسموحة فقط كما في DATA_MODEL §17.
- المعاملة ذرية وSECURITY INVOKER؛ `catalog.manage` مطلوب. `p_copy_size_groups` افتراضي true و`p_copy_sizes` false. عند اختيار بعض المقاسات، اترك p_copy_sizes=false.
- النتيجة JSON: `product_id, slug, updated_at, categories, genders, size_groups, sizes`; مرر updated_at كرمز التزامن الأول إلى save_product_definition.
- الأخطاء: ERP16/22/29 و23503/23505. slug conflict لا يترك صفاً جزئياً؛ Flutter يعيد المحاولة بلاحقة جديدة.
- اختبار SQL مع rollback مبلغ عنه: نجاح + مجموعتان + 6 مقاسات، 23505، ERP29، ERP22، 23503 بلا بقايا، ERP16 لمستخدم بلا صلاحية. REST/JWT غير متحقق.
- ACL المقروء يمنح EXECUTE لـauthenticated وservice_role ولا يمنحه لـanon؛ body يفرض catalog.manage. لا تختصرها إلى authenticated فقط دون تضييق ACL مستقل.

### أمان الدوال وViews
- B-53: مراجعة أجسام الدوال الخمس موثقة في BACKEND_REQUESTS وDATA_MODEL؛ لا سحب EXECUTE. هذه مراجعة كود وليست اختبار JWT.
- B-54: تبقى Views التكلفة الأربع SECURITY DEFINER بسبب حجب أعمدة التكلفة على الجداول الأصلية، واشتراط costs.view ونطاق الفرع/المستودع. اختبارات JWT الإيجابية/السلبية ما زالت مطلوبة.
- B-37/B-48 قيد الإغلاق: اختبارات JWT وتفعيل Leaked Password Protection من Auth Dashboard بيد المالك متبقية؛ تحذيرات Advisor لأربع views و54 دالة استثناءات موثقة.

## CAT-02 — عقد التكامل الإضافي 2026-12-02
- source يميز factory عن internal؛ barcode_type هو نوع الترميز وليس المصدر. البحث بالمسح على barcodes.barcode دون تقييد source.
- توليد الداخلي يستدعي assign_internal_barcode(p_variant)؛ لا يرسل Flutter source يدوياً. ACL EXECUTE لـauthenticated وservice_role وليس anon؛ الجسم يتطلب catalog.manage.
- SKU مستقل: product_variants.sku فريد؛ اقتراح model-code/color/size ومعاينته وتعديله مسؤولية Flutter ولا يثبتها وجود العمود.
- create_product_draft SECURITY INVOKER؛ ACL EXECUTE لـauthenticated وservice_role وليس anon؛ الجسم يفرض catalog.manage. اختبارات SQL/rollback ليست اختبار REST/JWT.
- رفع الصور أولاً إلى product-images ثم attach؛ فشل attach بعد الرفع قد يترك ملفاً يتيماً، والتنظيف B-04 مؤجل.
- الطباعة والمسح ضمن V1 بقرار R8؛ لا تتطلب migration جديدة بذاتها.


## قوالب الطباعة — عقد Flutter (2026-12-17)

التفاصيل الكاملة، حدود الأمان، migrations، وحالة الاختبارات: [PRINT_TEMPLATES_BACKEND.md](PRINT_TEMPLATES_BACKEND.md). هذا القسم هو ملخص نقاط التكامل العملية.

### الصلاحية والأخطاء

- أضف `print.templates.manage` إلى `KnownPermissionCodes` في Flutter؛ معرفها في القاعدة 47. تُمنح لمدير النظام وفق إعداد الصلاحيات.
- أضف `ERP31` إلى مفاتيح أخطاء تعارض النسخة (`ErpErrorKeys` أو `ServerErrorKeys`) و`ERP32` إلى مفاتيح قالب غير صالح.
- القراءة من `print_templates` متاحة للمستخدم المسجل؛ لا تنفذ INSERT/UPDATE/DELETE مباشرة. اكتب حصراً عبر RPC.

### حفظ القالب

- endpoint: `POST /rest/v1/rpc/save_print_template`.
- body: `p_template_id` (null للإنشاء)، `p_expected_updated_at` (null للإنشاء، وقيمة `updated_at` التي قرأها Flutter عند التعديل)، و`p_payload` كائن JSON جزئي.
- الحقول المعروفة: `name, kind, printer_role, width_mm, height_mm, schema_version, definition, is_default, is_active`. التعديل جزئي؛ الحقول غير المرسلة تبقى كما هي.
- `kind` في قاعدة البيانات هو `price_tag` وليس `priceTag`. لا تخلط بين `schema_version` ونسخة codec داخل `definition`.
- `definition` كائن JSON حتى 256 KiB؛ قاعدة البيانات تتحقق من نوعه وحجمه وتمنع HTML/السكربت، لكنها لا تفرض أسماء مفاتيح codec. مخطط Flutter/codec هو مرجع بنية عناصر القالب.
- ERP31: تعارض optimistic concurrency؛ أعد تحميل القالب واعرض التغييرات قبل إعادة المحاولة. ERP32: بيانات أو نوع أو قياسات أو تعريف غير صالح.
- لا يوجد delete RPC/حذف فعلي؛ استخدم `is_active=false`. قالب واحد افتراضي لكل `kind`؛ تعيين افتراضي جديد يزيل الصفة عن السابق.

### بيانات الطباعة

- endpoint: `POST /rest/v1/rpc/get_product_print_data`.
- body: `p_variant_ids: bigint[]`, `p_price_list_ids: bigint[]` (اختياري)، `p_currency_ids: bigint[]` (اختياري)، `p_at: timestamptz` (اختياري؛ الافتراضي الآن).
- الحدود: 500 متغير، 5 قوائم أسعار، 4 عملات. تكرار المعرفات يزال؛ المعرفات غير الموجودة تظهر في `missing_variant_ids`.
- يعيد بيانات المنتج/المتغير واللون المركب ومكوناته والمقاس والخامات والأقمشة وتعليمات العناية والباركود النشط والأسعار. لا يعيد التكلفة مطلقاً.
- الأسعار الأصلية والمحولة تسوى في الخادم عبر `resolve_price_detail`؛ القيمة المحولة تحمل `approximate: true`. السعر غير الموجود يعاد كحالة `missing`، ونقص سعر الصرف كـ`rate_missing`، دون إسقاط الاستجابة كلها.
- **حد أمني مهم:** عند طلب الأسعار تتطلب الدالة `catalog.manage` أو `pricing.manage` وتتحقق من أن القوائم فعالة، لكنها لا تطبق `get_allowed_price_lists` أو نطاق قوائم المستخدم. لذلك لا تعرض هذا RPC كآلية تفويض لقائمة أسعار بعينها؛ أي مستخدم يحمل إحدى الصلاحيتين يستطيع طلب أي قائمة فعالة بمعرفها. يلزم تضييق هذا النطاق في backend قبل الاعتماد على قوائم الأسعار المخصصة للمستخدم.

### صور القوالب

- ارفع الصور إلى bucket `print-assets`. القراءة عامة؛ الرفع والتعديل والحذف يتطلب `print.templates.manage`.
- الحد 2 MiB، والصيغ PNG/JPEG/WebP فقط؛ لا ترفع SVG. استخدم المسارات/الأسماء التي يعتمدها codec أو سياسة التطبيق، ولا تفترض أن bucket يحدد أسماء عناصر `definition`.

### حالة الاختبار

اختبارات SQL المذكورة في تقرير التنفيذ تمت داخل كتلة rollback، والجدول بقي فارغاً. المطابقة المباشرة للقاعدة أثبتت وجود الجدول وRPCs والصلاحية والأخطاء والـbucket. حالات السعر الناقص وسعر الصرف الناقص لم تتوفر في بيانات الاختبار الحية، واختبار PostgREST/JWT الفعلي غير مثبت هنا.

## دفعة 2026-12-19 — عقود A-76/B-75/B-73/B-71

**الحالة:** تأكد وجود migrations الأربعة والـschema الحالية على المشروع الاختباري؛ اختبارات SQL مُحاكى (JWT claims + SET LOCAL ROLE) فقط. ليست REST/PostgREST بـJWT موقّع. لا تنفيذ Flutter في هذه الدفعة.

### A-76 — قراءة أرصدة الطرف حسب نطاق المستخدم

- `GET /rest/v1/v_party_balances` و`GET /rest/v1/party_ledger_entries` يُصفّيان في الخادم بالفرع + القيود العامة. لا تعرض `balance` للمستخدم المقيد كإجمالي الشركة.
- `GET /rest/v1/v_party_balances_by_branch?select=party_id,party_name,party_type,currency_id,currency_code,branch_id,total_debit,total_credit,balance,last_entry_date,entries_count&party_id=eq.10`. INVOKER؛ يمكن تصفية الفروع في الخادم مع احترام RLS؛ `branch_id=is.null` يطلب القيود العامة؛ -1 شذوذ مصدر معروف مفقود/بلا فرع (مدير النظام فقط). لا تتعامل مع أي نوع مصدر مستقبلي كآمن دون تدقيق A-76.
- الطرف: balance = total_debit − total_credit لكل عملة. مثلاً زبون عليه 100 → +100، مورد له علينا 100 → -100، طرف بالدورين صافي +100 − 70 = +30؛ سلفة زبون مقبوضة سالبة؛ المرتجعات/الدفعات تخفض أثر الأصل. الحساب المالي: balance = total_in − total_out؛ موجب متاح، سالب عجز؛ حساب موجود بلا حركة يعيد 0.
- غياب صف الطرف لا يعني 0. لا جمع بين العملات أو إعادة حساب محاسبي في Flutter. ارفع إخفاء الأرصدة فقط بعد التحقق المناسب REST/JWT للنطاق، ولا تتجاوز RLS. تسجيل نوع القيد والفرع ضروري في A6/A7.

### B-75 — الحفظ الذري للطرف والدور

`POST /rest/v1/rpc/save_party_role`:

```json
{
  "p_party_id": null,
  "p_party": {"name": "زبون جديد", "party_type": "PERSON", "phone": "0911", "code": "CUST-100"},
  "p_role": "CUSTOMER",
  "p_role_id": null,
  "p_role_data": {"credit_limit": 100, "credit_limit_currency_id": 1},
  "p_addresses": [{"label": "المنزل", "address": "...", "is_default": true}]
}
```

- p_party_id=null ينشئ طرفاً (name وparty_type إلزاميان)، وإلا يحدد طرفاً موجوداً. p_party=null لا تعديل له. p_role= CUSTOMER أو SUPPLIER؛ p_role_id=null ينشئ دوراً، وإلا تعديل دور يخص نفس الطرف. مفاتيح غائبة تبقى كما هي؛ مجهولة ERP22.
- p_party: code, party_type (PERSON/COMPANY), name, phone, whatsapp, email, address, is_active, expected_updated_at.
- CUSTOMER p_role_data: customer_code, credit_limit, credit_limit_currency_id, default_price_list_id, is_active, expected_updated_at. الحد ≥0 وعملته فعالة ومطلوبة معه ومنازله ≤ decimal_places.
- SUPPLIER p_role_data: supplier_code, company_name, payment_terms_days (0..3650), default_currency_id (فعالة إن حددت), is_active, expected_updated_at.
- p_addresses للزبون فقط، ≤50؛ id, label, city, address, phone, is_default. id لتعديل جزئي لنفس الزبون، بدونه إدراج ويلزم address. لا حذف صريح أو ضمني. أكثر من افتراضي في الحمولة ERP22؛ الافتراضي الجديد يلغي القديم في المعاملة نفسها.
- النتيجة: `{party_id,role,role_id,party_updated_at,role_updated_at,addresses:[{id,label,city,address,phone,is_default}]}`؛ عناوين المورد []. احتفظ بنسختَي updated_at وأرسلهما خاماً في expected_updated_at داخل كائني الطرف والدور عند تعديل كل منهما. النسخة اختيارية خادمياً؛ Flutter يستخدمها في التعديل. التعارض ERP33 (مقارنة ms). قفل advisory لنفس الطرف؛ لم يُقَس تنافس جلستين.
- parties.manage للحفظ الكامل؛ purchasing.create فقط لدور SUPPLIER لطرف موجود ومرئي (p_party=null وp_addresses=null، يحتاج parties.view أو ما يعادله)، بلا إنشاء طرف أو تعديل الطرف. الخطأ ERP16 لعدم الصلاحية، ERP22 بيانات/طرف غير مرئي أو تكرار دور (details=role_exists;role_id=N) أو عنوان غير تابع، 23505 تكرار code/customer_code/supplier_code، 23503 FK. RLS باقية، لا anon.
- لا retry تلقائي لإنشاء طرف بعد timeout: حتى code فريد يمنع تكرار الصف لكنه لا يجعل الإرجاع idempotent. تحقق من وجود الطرف والدور وأعد تحميل النسخ. استبدل الحفظ المرحلي في A3 بالـRPC عند تنفيذ العميل؛ لا حذف يدوي عند فشل المعاملة. quick_add_customer للإضافة السريعة لا للنموذج الكامل.

### B-73 — المجاميع في فاتورة الشراء

`subtotal = Σ(round(quantity × unit_cost,4) − purchase_invoice_items.discount)` (صافي من خصومات البنود)، `discount` خصم رأس الفاتورة وحده، `tax = Σ(tax_amount)`، `total_amount = subtotal − discount + tax`. خصم الرأس يُوزَّع نسبةً إلى صافي البنود مرة واحدة. اختُبر خصم بند 100 من 1000 ورأس 50 → subtotal=900، total=850 (قبل الضريبة). الإجمالي قبل خصومات البنود في subtotal يرفض ERP22 عند عدم التطابق خارج سماحية 0.01؛ لا ترحيل.

- total_cost بعد الترحيل = صافي البند + ضريبته؛ لا يتضمن حصة خصم الرأس. قيمة تكلفة المخزون الفعلية من stock_movements.unit_cost. فرق التقريب المقبول ≤0.0001 × quantity لكل بند.
- قرار المالك: لا تغيير جسم post_purchase_invoice؛ صحح حاسبة B2 وpayload، ثم فعّل خصومات البنود بعد اختبارها، واعتمد القيم المعاد قراءتها من الخادم. 5/5 SQL مُحاكى، لا تحقق REST.

### B-71 — حالات المستندات

- عند POST /rest/v1/payments الافتراضي status=DRAFT (أرسل DRAFT صراحة أو Prefer: missing=default حسب الحاجة). لا ترسل null. حفظ رؤوس purchase_invoices (doc_status) وpurchase_returns وstock_transfers (status) DRAFT فقط خارج السياق الموثوق. كل تغيير فعلي مباشر للحالة يُرفض ERP02 (حتى ERP SUPER_ADMIN)، بما في ذلك APPROVED/IN_TRANSIT/RECEIVED؛ نفس القيمة لا تعد انتقالاً، الحراس القائمة وRLS تبقى فعالة.
- للانتقال استخدم `POST /rest/v1/rpc/` مع `post_payment(p_payment_id)`، `reverse_payment(p_payment_id,p_reason)`، `post_purchase_invoice(p_invoice_id)`، `post_purchase_return(p_return_id)`، `approve_transfer(p_transfer_id)`، `ship_transfer(p_transfer_id,p_items)`، `receive_transfer(p_transfer_id,p_items)`، `cancel_transfer(p_transfer_id)` (DRAFT أو APPROVED). لا RPC لعكس مرتجع شراء مرحّل؛ لا PATCH كبديل.
- ERP02 انتقال محظور؛ ERP16 تفويض RPC؛ ERP01 مستند مقفل؛ ERP03 بنود مقفلة؛ ERP22 حالة/مدخل غير صالح. لا إعادة ترحيل أعمى بعد timeout. لا كشف sys_begin، ولا DML للحركات. stock_adjustments لم يُعدل. B-70 حفظ المسودة الذري لاحقاً دون تغيير status من الحمولة.

### حالة التحقق

SQL مُحاكى: A-76 اختبارات الفروع والأدوار/anon، B-75 23/23، B-73 5/5، B-71 119/119؛ ROLLBACK وعدم بقاء fixtures بحسب التقارير. فحص الكتالوج أثبت العقود البنيوية. REST/JWT حقيقي لجميع الحالات غير متحقق؛ لا تختزل القبول إلى SQL owner أو CI. [الملفات والقرارات والحدود](applied_migrations/2026-12-19/README.md).
