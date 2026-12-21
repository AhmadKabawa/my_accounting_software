# مسار إدخال البضاعة V2 — حالة التنفيذ B

> **تحديث Backend/Flutter 2026-12-20 (الحالة الحالية، والسجل أدناه تاريخي):** B-70 مطبّق ذرياً لمسودات فواتير الشراء عبر `save_purchase_invoice_draft`؛ لا يغلق بقية أنواع مستندات B. B-71 حمايته مقوّاة على 9 جداول بنود بشرط postgres + sys_active؛ أُعيد اختبار فاتورة الشراء فقط. B-72 يرفض تكلفة الصفر في `post_opening_stock`. B-73: subtotal صافي خصومات البنود، وخصم الرأس منفصل؛ Flutter صار يرسل الحقول المدخلة فقط ويفعّل خصم السطر ويقرأ المجاميع الخادمية. REST/JWT الحقيقي والدفع بعد الترحيل لم يُختبرا. [سجل migrations المطبقة](../../backend/applied_migrations/2026-12-20/README.md).

> **تحديث Backend 2026-12-19 (تحديث تاريخي):** B-71 مطبّق + SQL مُحاكى 119/119: payments يبدأ DRAFT، الانتقال عبر RPC فقط. B-73 مُطبَّق توثيق + 5/5 SQL مُحاكى: subtotal صافي خصومات البنود؛ discount رأس فقط، لا تعديل الدالة المالية. على B2 تصحيح الحاسبة/الحمولة وإعادة تفعيل خصم البند بعد الاختبار. لا تغيير كود Flutter هنا؛ B-70/72 بقيا مفتوحين وREST/JWT غير متحقق. [سجل الدفعة](../../backend/applied_migrations/2026-12-19/README.md).

> المسار: المشتريات، سندات الدفع/القبض، المخزون، والأرصدة الافتتاحية.
> الملكية: B فقط. لا يشمل البيع وPOS، ولا يملك أي ملف من A.
> آخر تحديث: 2026-12-19.
> الفرع: `feat/v2-intake-b` من `vscode`.

## 1. الحالة العامة

- المرحلة الحالية: **B2 + B3 — تنفيذ أولي لقواعد الحساب والتخصيص في Domain**.
- الأساس عند إنشاء الفرع: `vscode`، SHA `fc8f2d9ba450d849842f5a1b58160ef0b8be990f`.
- لا تغييرات Flutter/Dart، ولا migrations، ولا كتابة إلى Supabase.
- فحص قاعدة الاختبار كان للقراءة فقط على المشروع `mgtkjmkaydqrugvhplci`.
- B0 يثبت وجود الكائنات وبنية العقود فقط؛ لا يثبت REST/PostgREST أو JWT أو RLS سلوكياً، ولا صحة البيانات الحية في الإنتاج.
- عند أول فحص B0 لم يكن ملف حالة A موجوداً بعد. قبل تسليم B0 ظهر docs/archive/reports/V2_INTAKE_A_STATUS.md على feat/v2-intake-a، ويصف A0 توثيقاً فقط دون كود إنتاج؛ رأس A الحالي a4f683392d236eceb40650f8636bbae9067f8ee7. لا أعدّل فرع A، وسأعيد قراءة ملفه عند بدء كل مرحلة.

## 2. المراجع التي تمت مراجعتها
- [تحليل الشاشات المتبقية في المسارين A وB]( https://github.com/AhmadKabawa/my_accounting_software/blob/feat/finance-module-foundation/docs/implementation/REMAINING_SCREENS_A_B.md ) — شرح الواجهات والتبويبات والمحررات والاعتماديات المتبقية.

- `AGENTS.md` و`CLAUDE.md`.
- المعمارية: `ARCHITECTURE_RULES.md`، `CORE_MAP.md`، `CORE_USAGE.md`، `FEATURE_CHECKLIST.md`، `FEATURE_TEMPLATE.md`، `KNOWN_PITFALLS.md`، `LOCALIZATION.md`، `SECURITY_DECISIONS.md`، ADR-0004 وADR-0007 وADR-0008.
- التصميم: `SCREEN_BUILD_PLAYBOOK.md`، `design/README.md`، `SCREEN_UIUX_SPEC_TEMPLATE.md`.
- النطاق والقرارات: `V2_SCOPE.md`، `V1_SCOPE.md`، `OPEN_DECISIONS.md`.
- الخلفية: أقسام الجداول والدوال والـViews ذات الصلة في `DATA_MODEL.md`، وواجهات REST/RPC في `SUPABASE_API_INTEGRATION.md`، و`GET_MY_ACCESS.md`، و`BACKEND_REQUESTS.md`.
- السيناريوهات: `06_purchasing.md` (S21–S24)، `07_inventory.md` (S25–S29 وS66 وS71)، `08_finance.md` (S30 وS31 وS68 وS79)، S77 في `02_structure_settings.md`، وA1–A4.
- خرائط التنقل والاعتماد: `ERP_Screen_Navigation_Map.md` و`ERP_System_Dependency_Map.md`.
- المكونات: `Missing_UI_Components_Priority_Plan.md` و`COMPONENT_WORK_ORDER.md`.

## 3. مصفوفة كائنات Backend — وجود موثق ومقروء من القاعدة

التعريفات أدناه قورنت مع DATA_MODEL ثم فُحص وجود الجداول/الدوال/الـViews في كتالوج مشروع الاختبار. «مطبّق» هنا تعني وجود الكائن في القاعدة؛ «متحقّق» تعني تحقق الاسم/التوقيع/الأعمدة البنيوية فقط. لا تعني اختبار RPC أو RLS عبر JWT.

| الكائن | في DATA_MODEL | القاعدة الحية | نتيجة B0 |
|---|---|---|---|
| `purchase_invoices` | مكتوب | موجود | مطبّق بنيوياً؛ الأعمدة والقيود موثقة |
| `purchase_invoice_items` | مكتوب | موجود | مطبّق بنيوياً؛ FK للفاتورة والمتغير والمستودع |
| `purchase_returns` | مكتوب | موجود | مطبّق بنيوياً |
| `purchase_return_items` | مكتوب | موجود | مطبّق بنيوياً؛ FK إلى بند فاتورة الشراء |
| `post_purchase_invoice(p_invoice_id bigint)` | مكتوب | موجود، SECURITY DEFINER، JSONB | التوقيع متحقق |
| `post_purchase_return(p_return_id bigint)` | مكتوب | موجود، SECURITY DEFINER، JSONB | التوقيع متحقق |
| `payments` | مكتوب | موجود | مطبّق بنيوياً؛ ملاحظة الحالة أدناه |
| `payment_lines` | مكتوب | موجود | مطبّق بنيوياً |
| `payment_allocations` | مكتوب | موجود | مطبّق بنيوياً |
| `post_payment(p_payment_id bigint)` | مكتوب | موجود، SECURITY DEFINER، JSONB | التوقيع متحقق |
| `reverse_payment(p_payment_id bigint, p_reason text)` | مكتوب | موجود، SECURITY DEFINER، JSONB | التوقيع متحقق |
| `stock_transfers` | مكتوب | موجود | مطبّق بنيوياً |
| `stock_transfer_items` | مكتوب | موجود | مطبّق بنيوياً |
| `approve_transfer(p_transfer_id bigint)` | مكتوب | موجود، SECURITY DEFINER، JSONB | التوقيع متحقق |
| `ship_transfer(p_transfer_id bigint, p_items jsonb)` | مكتوب | موجود، SECURITY DEFINER، JSONB | التوقيع متحقق |
| `receive_transfer(p_transfer_id bigint, p_items jsonb)` | مكتوب | موجود، SECURITY DEFINER، JSONB | التوقيع متحقق |
| `cancel_transfer(p_transfer_id bigint)` | مكتوب | موجود، SECURITY DEFINER، JSONB | التوقيع متحقق |
| `stock_adjustments` | مكتوب | موجود | مطبّق بنيوياً |
| `stock_adjustment_items` | مكتوب | موجود | مطبّق بنيوياً |
| `post_stock_adjustment(p_adjustment_id bigint)` | مكتوب | موجود، SECURITY DEFINER، JSONB | التوقيع متحقق |
| `reverse_stock_adjustment(p_adjustment_id bigint, p_reason text)` | مكتوب | موجود، SECURITY DEFINER، JSONB | التوقيع متحقق |
| `variant_reorder_levels` | مكتوب | موجود | مطبّق بنيوياً؛ UNIQUE على (variant_id, warehouse_id) |
| `v_stock_available` | مكتوب | موجود | View موجود |
| `v_low_stock` | مكتوب | موجود | View موجود |
| `v_stock_in_transit` | مكتوب | موجود | View موجود |
| `v_transfer_discrepancies` | مكتوب | موجود | View موجود |
| `v_transfer_costs` | مكتوب | موجود | View موجود؛ بيانات التكلفة خلف قيد costs.view |
| `v_stock_movements_costs` | مكتوب | موجود | View موجود؛ بيانات التكلفة خلف قيد costs.view |
| `v_open_documents` | مكتوب | موجود | View موجود |
| `opening_readiness()` | مكتوب | موجود، SECURITY DEFINER، JSONB | التوقيع متحقق |
| `save_purchase_invoice_draft(p_invoice_id bigint, p_header jsonb, p_items jsonb)` | مضاف 2026-12-20 | موجود، SECURITY INVOKER، JSONB | حفظ ذري لمسودة فاتورة الشراء فقط؛ لا REST/JWT |
| `post_opening_stock(p_warehouse bigint, p_date timestamptz, p_items jsonb)` | مكتوب | موجود، SECURITY DEFINER، JSONB | يرفض unit_cost <= 0 (B-72) |
| `post_opening_cash(p_financial_account bigint, p_amount numeric, p_date timestamptz, p_notes text)` | مكتوب | موجود، SECURITY DEFINER، JSONB | التوقيع متحقق |
| `post_opening_party_balance(p_party bigint, p_kind text, p_currency bigint, p_amount numeric, p_date timestamptz)` | مكتوب | موجود، SECURITY DEFINER، JSONB | التوقيع متحقق |

### تفاصيل بنيوية مؤثرة في التنفيذ

- فاتورة الشراء: `purchase_invoices.doc_status` الافتراضي DRAFT، و`payment_status` الافتراضي UNPAID. `save_purchase_invoice_draft` يفرض كمية وتكلفة موجبتين؛ لكن قيد جدول `purchase_invoice_items` نفسه ما زال يسمح بـunit_cost=0، لذا لا تستخدم DML المباشر عبر REST للبنود.
- المرتجع: `purchase_returns.status` الافتراضي DRAFT؛ `CASH_REFUND` عند POSTED يتطلب `refund_payment_id`، ومرجع بند المرتجع `purchase_invoice_item_id` إلزامي.
- الدفع: القيم في DATA_MODEL هي `payment_type = SUPPLIER_PAYMENT | CUSTOMER_RECEIPT | EMPLOYEE_PAYMENT | OWNER_WITHDRAWAL | OWNER_CONTRIBUTION | REFUND`، و`payment_context = ON_PURCHASE_RECEIPT | REGULAR_PAYMENT | ADVANCE_PAYMENT | SALE_RECEIPT`. طرق الدفع: CASH وCARD وBANK_TRANSFER وCHEQUE وE_WALLET. أنواع B المسموحة في الواجهة فقط: SUPPLIER_PAYMENT وCUSTOMER_RECEIPT وREFUND؛ لا الموظفين/الملاك.
- `payments.status` يبدأ DRAFT بعد B-71، وانتقالات الحالة الفعلية محمية عبر `trg_b71_status_context`. حارس البنود المشترك `protect_posted_children` يشترط postgres + `sys_active()` على تسعة جداول فرعية. أُعيد اختبار مسار فاتورة الشراء فقط؛ بقية المسارات الثمانية تحتاج اختبارات مستقلة، وREST/JWT غير متحقق.
- أنواع المستودعات من CHECK الحي: GENERAL وSHOP_FLOOR وCENTRAL وRETURNS وDAMAGED. الاستلام يرشّح المستودعات الفعالة والمسموحة، ويستبعد RETURNS وDAMAGED من مستودع الاستلام العادي؛ المركزي يتطلب `warehouse.central.access`.
- أسباب الجرد من CHECK: COUNT_CORRECTION وDAMAGE وLOSS وFOUND وOTHER.
- حالات التحويل: DRAFT وAPPROVED وIN_TRANSIT وRECEIVED وCANCELLED. بنود التحويل تقيد الكمية المستلمة + التالفة + المفقودة بألا تتجاوز المشحونة؛ التطبيق يفرض المساواة قبل الإرسال وفق عقد S27.
- `variant_reorder_levels`: الحد الأدنى وكمية إعادة الطلب غير سالبتين، وUNIQUE على زوج المتغير/المستودع.
- `v_transfer_discrepancies` يعيد `unit_cost` و`loss_value` كـNULL صراحةً في تعريف الـView؛ لا تُقرأ التكلفة منه. `v_transfer_costs` وحده يعرض تكلفة التحويل/قيمة الخسارة بشرط `costs.view` ونطاق المستودع. و`v_stock_movements_costs` يفرض `costs.view` و`can_access_warehouse` داخل الـView.
- علاقة المسح: `barcodes.variant_id → product_variants.id`؛ والباركود يملك `barcode`, `barcode_type`, `is_primary`, `is_active`, `source`. لا يوجد ربط عبوة. بنود الشراء والمرتجعات والتحويلات والجرد تشير مباشرة إلى `product_variants.id`. يقتصر المسح في الويب على HID/لوحة المفاتيح وEnter؛ لا نفترض كاميرا.

### الدفع عند استلام المشتريات

- `post_purchase_invoice` يقبل معرف الفاتورة فقط؛ لا يستقبل حساباً مالياً أو وسيلة دفع أو مبلغاً ولا ينفّذ الدفع في نفس الطلب.
- لا توجد RPC ذرية لحفظ مسودة الفاتورة/المرتجع/السند/التحويل/الجرد في قائمة الدوال المفحوصة.
- لذلك تنفيذ B2 يرحّل الفاتورة أولاً ثم ينشئ/يرحّل دفعة `ON_PURCHASE_RECEIPT` منفصلة. فشل الدفع يبقي الفاتورة POSTED غير مدفوعة، ويظهر تنبيه وإعادة محاولة للدفع وحده؛ لا عكس تلقائياً.

## 4. جرد Core

| المطلوب | الموجود | القرار |
|---|---|---|
| EditableGrid | لا يوجد Widget بهذا الاسم؛ `AppDataTable` جدول عرض/اختيار، وليس شبكة تحرير خلايا | لا نبني بديلاً عاماً. |
| Matrix editor | `AppMatrixEditor` + `MatrixController` + layers/rows/columns + bulk apply + keyboard/scan cursor + disabled/locked cells + undo/redo | يعاد استخدامه أساساً لـVariantMatrixEntry؛ نتحقق من ملاءمته لحقول الكمية والتكلفة ونضيف فقط فجوة عامة مثبتة. |
| ScanService | موجود في `core/platform/scan` | يعتمد عليه عبر Core فقط؛ لا adapter خاص بالميزة. |
| AppScanInput | موجود في `core/presentation/widgets/app_scan_input` | يعاد استخدامه لمسح HID مع Enter. |
| AppStepper | موجود | مناسب لمعالج FIN-09، وليس شريط حالات مستند. |
| AppDataTable / AppDataView | موجودان؛ يدعمان حالات العرض والفرز والترقيم من الخادم | يعاد استخدامهما للقوائم، ولا فرز/ترقيم محلي. |
| AppFormDialog | موجود | يعاد استخدامه للنماذج والحوار المتجاوب. |
| StatusStepper | غير موجود | مكوّن Core جديد لحالات المستند والتحويل. |
| StickySummaryBar | غير موجود | مكوّن Core جديد، مع حالات اتزان/اختلال دون منطق أعمال. |
| BalanceStrip | غير موجود | مكوّن Core جديد لعرض الرصيد قبل/بعد. |
| AllocationTable | غير موجود | مكوّن Core جديد؛ التوزيع والحسابات تبقى في Domain/Cubit. |
| VariantMatrixEntry | لا يوجد بهذا العقد؛ `AppMatrixEditor` عام موجود | مكوّن تكامل Core رقيق فقط إن ثبتت فجوة مشتركة؛ يُستخدم في الشراء والأرصدة الافتتاحية، مع إبقاء تحويل بيانات المتغيرات في Feature. |

الاختبارات الحالية التي ستُراجع قبل أي توسيع: `test/core/presentation/widgets/app_matrix_editor/`، `app_stepper_test.dart`، `app_data_table_selection_test.dart`، `app_form_dialog/`، واختبارات Scan في `test/core/platform/scan/`.

## 5. أسماء الميزات ونقاط الدخول

تُنشأ الميزات في المسارات التالية دون استيراد ميزات مالية شقيقة أو أطراف A:

- `lib/app/features/purchasing/`
- `lib/app/features/inventory/`
- `lib/app/features/finance/payments/`
- `lib/app/features/finance/opening_balances/`

لكل ميزة مجلدات `domain/`, `data/`, `presentation/`, `di/` فقط عندما يوجد محتوى فعلي. نقاط التوصيل المشتركة إضافة فقط: `lib/app/routing/route_registry.dart`، `lib/app/routing/app_go_router.dart`، `lib/app/app_di.dart`، و`lib/app/localization/key_registry.dart`. تُعلن Routes في ملف كل Feature وحده، ولا يستورد B من أي Feature أخرى إلا ملف routes عند الربط المسموح.

مسارات B حسب النمط القائم:
- Purchasing: `/purchasing/invoices`, `/purchasing/invoices/new`, `/purchasing/invoices/:id`, و`/purchasing/returns`, `/purchasing/returns/new`, `/purchasing/returns/:id`.
- Payments: `/finance/payments`, `/finance/payments/new`, `/finance/payments/:id`.
- Inventory: `/inventory/balances`, `/inventory/variants/:variantId`, `/inventory/transfers`, `/inventory/transfers/new`, `/inventory/transfers/:id`, `/inventory/adjustments`, `/inventory/adjustments/new`, `/inventory/adjustments/:id`, `/inventory/damaged`, `/inventory/reorder-levels`.
- Opening balances: `/finance/opening-balances`.

الروابط إلى الموردين، الحسابات المالية، كشف الحساب، والإعدادات تبقى معلّقة كنصوص حتى توجد Routes الطرف A في `vscode`. لا نستورد Cubit أو Repository أو شاشة من A.

## 6. حالة Backend الحالية بعد فحص 2026-12-20

- **B-70 — حفظ مسودة الشراء:** RPC ذرية `save_purchase_invoice_draft(p_invoice_id, p_header, p_items)` موجودة ومطبّقة على مشروع الاختبار. Flutter يرسل الرأس والبنود في طلب واحد؛ التعديل يرسل كل البنود، والخادم يحذف البنود المستبعدة ويحسب الإجماليات. التغطية الحالية لفواتير الشراء فقط؛ المرتجعات والسندات والتحويلات والجرد خارج التنفيذ الحالي.
- **B-71 — انتقالات الحالة/حماية البنود:** حارس الانتقال المباشر موجود. حارس البنود المشترك صار يتطلب `current_user = 'postgres'` و`erp.sys_active()` معاً. الكتالوج يثبت 9 triggers على جداول البنود؛ أُعيد اختبار فاتورة الشراء، وتبقى بقية مسارات الترحيل غير مختبرة.
- **B-72 — التكلفة الافتتاحية:** `post_opening_stock` يرفض NULL والصفر والسالب؛ اختبار الصفر أُعيد بعد الإصلاح ورفضه الخادم.
- **B-73 — خصومات الشراء:** subtotal الخادمي بعد خصومات البنود؛ discount للرأس وحده؛ الضريبة مجموع tax_amount؛ الإجمالي = subtotal - discount + tax. Flutter لم يعد يرسل المجاميع أو total_cost، ويسمح بخصم السطر.
- **حارس المستودع:** trigger على `purchase_invoice_items` يرفض المستودع غير الفعال بـERP22 والمستودع المرتبط بفرع مختلف عن فرع الفاتورة بـERP16. المستودع ذو branch_id فارغ يبقى عاماً ومسموحاً وفق العقد الحالي.
- **حدود الاختبار:** الفحوص المذكورة SQL داخل معاملات rollback ومحاكاة أدوار/claims؛ لم يُنفذ HTTP/PostgREST مع JWT موقّع. الدفع بعد ترحيل الفاتورة ثم إعادة محاولة الدفع وحده لم يُختبر. `tax_amount` يظل مدخلاً من العميل ويحتاج حسم شمول الضريبة.

## 7. القرارات التنفيذية المسجلة

- ألتزم حرفياً بقرارات I-01 إلى I-16 في التكليف، وبخاصة Money وعدم استعمال double، وعدم حساب المتوسط المرجّح في Flutter، وقراءة الصلاحيات من get_my_access، وعدم تعديل المستندات المرحلة، وعدم الكتابة في المخزون أو الأرصدة إلا عبر RPC.
- لا أعيد فتح قرارات المنتج المعتمدة ولا أعدل `OPEN_DECISIONS.md`؛ تحريره في A0 من مسؤولية A.
- اعتماد RPC `save_purchase_invoice_draft` للحفظ الذري لمسودات فواتير الشراء؛ لا يُستخدم تسلسل الرأس/البنود المنفصل لهذه الفواتير.
- لا أستخدم بيانات اختبار/وهمية في الشاشات الإنتاجية.
- B0 لا يتطلب قراراً جديداً من المالك؛ الفجوات أعلاه طلبات Backend موثقة وليست أسئلة توقف.

## 8. الاختبارات والحدود

- B0: فحص قراءة فقط من كتالوج Supabase (وجود الجداول والدوال والـViews، أنواع CHECK، العلاقات، triggers، وتواقيع RPC) ومقارنة مع DATA_MODEL وSUPABASE_API_INTEGRATION.
- لم تُشغّل Flutter/Dart محلياً؛ لا SDK وفق التكليف.
- لم يُجر اختبار REST/PostgREST أو JWT/RLS، ولم تُختبر الأدوار السبعة أو ERP16، ولم يُختبر rollback أو الفترات المغلقة، ولم يُختبر تطابق القيود/المخزون/المتوسط المرجّح.
- لا يُعلن B0 «متحققاً سلوكياً» قبل CI الخاص بالـPR، ولا يثبت CI تكامل REST/JWT.

### اختبارات القبول المتبقية للمالك

1. JWT بالأدوار السبعة للقراءة والكتابة والرفض ERP16 لكل RPC كتابة.
2. التحقق من منع الترحيل المباشر للمسودات بعد معالجة B-71.
3. الفترة المغلقة ERP08 والفترة المقفلة ERP13.
4. مطابقة رصيد المخزون مع مجموع الحركات بعد كل ترحيل شراء/مرتجع/تحويل/جرد/افتتاحي.
5. مطابقة المتوسط المرجّح الذي تحسبه القاعدة فقط.
6. توازن القيود المحاسبية وسجل الطرف والحساب المالي.
7. اختبار الدفع عند الاستلام: نجاح الفاتورة وفشل الدفعة ثم إعادة محاولة الدفع وحده.
8. اختبار عدم إظهار بيانات التكلفة لمن لا يملك `costs.view`، خصوصاً Views `barrier`.
9. اختبار `opening_readiness()` والقيود التي تمنع تكرار بند الرصيد الافتتاحي.

## 9. سجل المراحل

| المرحلة | الحالة | SHA | CI | ما تبقى |
|---|---|---|---|---|
| B0 الاكتشاف والتوثيق | مكتمل توثيقياً؛ CI محجوب بفشلين سابقين في الأساس | `20d8dc9ba4bf1434c48bd8a0651b3c6abf7b223b` | [run #12874](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50412839371) — FAIL؛ لا يوجد run أخضر | الفشل نفسه مثبت على `vscode` SHA الأساسي؛ لا يمكن إصلاحه ضمن ملكية B. لا تبدأ B1 قبل إصلاح الأساس خارج هذا المسار.
| B1 Core | محجوبة — لم تبدأ | — | — | تنتظر CI أخضر بعد معالجة فشل الأساس خارج ملكية B |
| B2 فواتير الشراء | قيد التنفيذ — RPC ذرية متصلة، خصومات البنود مفعّلة، وإعادة قراءة المجاميع الخادمية | `pending` | ينتظر CI على فرع الإصلاح | ما زالت واجهات/تدفق الدفع واختبارات REST/JWT والقبول النهائي مفتوحة |
| B3 السندات | قيد التنفيذ — تخطيط تخصيص الأقدم أولاً وFX صريح واختبارات أولية | `pending` | ينتظر CI للدفعة B2+B3 | ما زال يلزم API/Repository/Cubit/UI/Routes واختبارات التدفق والتكامل |
| B4 الأرصدة والحركة | لم تبدأ | — | — | مواصفة وتغطية الحقول/التكامل قبل الكود |
| B5 المرتجعات | لم تبدأ | — | — | مواصفة وتغطية الحقول/التكامل قبل الكود |
| B6 التحويلات | لم تبدأ | — | — | مواصفة وتغطية الحقول/التكامل قبل الكود |
| B7 الجرد | لم تبدأ | — | — | مواصفة وتغطية الحقول/التكامل قبل الكود |
| B8 التالف | لم تبدأ | — | — | مواصفة وتغطية الحقول/التكامل قبل الكود |
| B9 إعادة الطلب | لم تبدأ | — | — | مواصفة وتغطية الحقول/التكامل قبل الكود |
| B10 الأرصدة الافتتاحية | لم تبدأ | — | — | مواصفة وتغطية الحقول/التكامل قبل الكود |
| B11 الربط والإغلاق | لم تبدأ | — | — | Routes A، قبول المالك، CI نهائي |


## 10. بوابة CI للمرحلة B0 — 2026-12-18

- Commit المختبَر: `20d8dc9ba4bf1434c48bd8a0651b3c6abf7b223b`.
- PR run #12874: [Flutter CI](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50412839371) — **FAIL**.
- Analyze: SUCCESS.
- Full tests: shard 0/5 SUCCESS، 2/5 SUCCESS، 4/5 SUCCESS؛ shard 1/5 FAIL وshard 3/5 FAIL.
- Targeted test: SKIPPED لعدم وجود تغيير Dart.
- CI gate: FAIL. لا يوجد SHA أخضر لهذه المرحلة.

### أخطاء CI المثبتة

1. **shard 1/5 — اختبارات حدود الأسطر:** `ui_quality_gate_test.dart / P-06` يفشل بسبب ملفات خارج ملكية B:
   - `finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog.dart` (399 سطراً).
   - `finance/currencies/presentation/dialogs/currency_editor_dialog.dart` (306 أسطر).
   - `catalog/products/details/pricing/presentation/dialogs/product_pricing_dialogs.dart` (313 سطراً).
   - `crud_screens_use_engine_test.dart` يفشل أيضاً بسبب `finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_list_config.dart` الذي يتجاوز 250 سطراً.
2. **shard 3/5 — اختبار عقد كتالوج خارج النطاق:** `catalog_lookup_kind_consistency_test.dart`، الاختبار `lookup datasource covers each kind and its query projection`، يتوقع فرع الإسقاط `CatalogLookupKind.brands || CatalogLookupKind.categories || CatalogLookupKind.tags => 'slug'` لكنه يجد import `api_result.dart` في الموضع المتوقع.

### إثبات أن الفشل سابق لـB

- تشغيل `vscode` السابق #12702 على SHA الأساسي نفسه `fc8f2d9ba450d849842f5a1b58160ef0b8be990f` كان FAIL أيضاً: [run #12702](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50404327865).
- shard 1/5 في التشغيل السابق فشل في P-06 وحدود أسطر exchange_rates نفسها، وبالأسماء والأعداد نفسها.
- shard 3/5 في التشغيل السابق فشل في اختبار `catalog_lookup_kind_consistency_test.dart` نفسه وبالرسالة نفسها.
- PR B0 يغيّر ملفين توثيقيين فقط؛ لا يغيّر أي ملف Dart أو ملفات العملات/أسعار الصرف/الكتالوج/التسعير. لذلك لا يمكن إصلاح هذين الفشلين من مسار B دون خرق الملكية.

**قرار التنفيذ السابق:** لا أعدّل الملفات المحظورة، ولا أغيّر workflow، ولا أتجاوز بوابة CI. عولجت موانع CI المثبتة بموافقة المالك، وأصبح B0 أخضر على run #50425680835. REST/JWT وRLS وقبول الأدوار السبعة تبقى NOT_VERIFIED.

## 11. بوابة B0 الخضراء وبدء B1 — 2026-12-19

- الرأس المختبَر: `0bf74a09d6dc519abf2b6c1146b1da3fced52c21`.
- [run #50425680835](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50425680835): Analyze SUCCESS، وجميع shards 0/5 إلى 4/5 SUCCESS، وCI gate SUCCESS.
- إصلاحات موانع CI خارج الملكية الأصلية تمت بعد موافقة المالك: تفكيك ملفات واجهة العملات/أسعار الصرف/التسعير التي تجاوزت حد الأسطر، وتعديل اختبار lookup ليتسامح مع تنسيق الأسطر دون تغيير سلوك المصدر.
- مراجعة A: `feat/v2-intake-a` عند `9a7cdb501f59d7f7d9cf263ffbee27de4d5f039a`، وملف الحالة يعلن A0. الفرعان متفرعان عن `vscode`؛ لا ندمج A في B ولا نعدّل ملفات ملكية A.
- بدأ B1 بعد تحقق CI الأخضر. لا يبدأ B2 قبل اكتمال B1 ونجاح CI على رأسه.
- B1 يتطلب StatusStepper وStickySummaryBar وBalanceStrip وAllocationTable وVariantMatrixEntry. يعاد استخدام AppStepper وAppMatrixEditor ولا تُنسخ وظائفهما إلى Feature.



## 12. بدء دفعة B2 + B3 — 2026-12-19

- تحقق B1: [run #50427166474](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50427166474) أخضر بالكامل: Analyze، shards 0/5–4/5، وCI gate.
- بدأ تنفيذ B2+B3 بعد تحقق البوابة:
  - B2: PurchaseInvoiceAmounts يحسب كمية × تكلفة والخصومات والضريبة باستخدام Money/Decimal، ويرفض الكمية أو التكلفة غير الموجبة والخصومات المتجاوزة. لا يحسب متوسط التكلفة ولا يحدد اتجاه تحويل العملة.
  - B3: PaymentAllocationPlanner يوزع الدفع بنفس العملة على المستندات الأقدم أولاً مع كسر التعادل بالمعرف، ويترك الباقي كسلفة؛ العملات المختلفة تتطلب مبالغ تسوية/مصدر وسعر صرف موجباً صريحاً.
- أضيفت اختبارات وحدات للحسابات والتخصيص. هذه بداية تنفيذ وليست إغلاقاً للمرحلتين؛ ما زال يلزم ربط API/Repository/Presentation والـroutes والاختبارات المتكاملة.
- لا كتابة إلى Supabase أو migrations أو تعديل مسارات A أو تسجيل routes على مستوى التطبيق في هذه الدفعة.

- أضيفت عقود Domain أولية لفاتورة الشراء ومسودتها ولسند الدفع/القبض ومسودته؛ تتحقق من المورد/الفرع/العملة/الأسطر، وتفرض التكلفة والكمية الموجبتين، وتفرض FX صريحاً موجباً عند اختلاف العملة. لم تُنشأ أي واجهة أو طلب شبكة حتى الآن.


## B1–B3 progress update — 2026-12-18

- **B1:** Core component layer CI is green on run #50427166474: Analyze, all five full-test shards, and CI Gate succeeded.
- **B2 (purchase invoices):** domain entities/drafts, preview calculator, supplier default-currency lookup, latest approved FX-rate lookup, draft persistence, post_purchase_invoice wrapper, and persisted-total re-read are in progress. Invoice-level discount is supported. Per-line discount is deliberately blocked pending B-73. Pay-on-receipt remains a separate payment step because there is no atomic invoice+payment RPC.
- **B3 (payments):** payment voucher entities/drafts, strict direction/line-type checks, full allocation validation, oldest-first same-currency planner, open-document lookup, draft CRUD, and wrappers for post_payment, reverse_payment, and apply_advance are in progress. ADVANCE_APPLICATION is only created by apply_advance; Flutter does not insert it directly.
- **Not complete yet:** list/editor screens, account/party selection UX, app-level DI and route registration, invoice→payment retry orchestration, and final tests/CI for the B2+B3 implementation.
- **No database writes or migrations were applied.** Backend gaps B-70/B-71/B-72 remain open; B-73 was added after inspecting the live test-project function body.


## 13. استئناف وتدقيق الرأس السابق — 2026-12-19

- PR #250 Draft إلى vscode؛ لا دمج. الرأس عند الاستئناف `da553b3bd4a57ca81f282f357a79520274679436`، والأساس `fc8f2d9ba450d849842f5a1b58160ef0b8be990f`، behind=0.
- تم فحص نتائج [Flutter CI #13153](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50431290561) لهذا الرأس: Analyze SUCCESS، shards 0/5–4/5 SUCCESS، CI gate SUCCESS؛ targeted skipped. هذا تحقق للاختبارات الحالية فقط، لا يعني اكتمال B2/B3.
- تمت قراءة حالة A من feat/v2-intake-a؛ A0 توثيقي حسب الملف. لا استيراد أو تغيير A.
- المراجعة كشفت أن التنفيذ السابق بدأ B2/B3 معاً قبل اكتمال مواصفة كل منهما، وترك DI غير موصول ومسارات وواجهات غير موجودة. أضيفت المواصفات وتغطية الحقول وأثر التكامل قبل استئناف الكود.
- فجوات تدقيق B2/B3: تحديث المسودات يحذف كل البنود/الأسطر بدلاً من diff ويعيد كتابة DRAFT في PATCH، ومع الفشل الجزئي لا يعيد تحميل المستند؛ تصفية سندات all قد تجلب أنواعاً خارج B وتفشل mapping؛ التخصيص يحتاج ترتيب الاستحقاق؛ reason_id غير موصول؛ لا اختبار REST/JWT. لا يُعد أي منهما منتهياً.
- قرار: استكمال B2 قبل إغلاق B3. رقم purchase_invoices.invoice_number هو رقم فاتورة المورد وفق S21 وDATA_MODEL؛ معرف النظام للعرض فقط. لا اختراع عمود إضافي. B-73 حجب خصم السطر، ولا migration.
- الملفات الجديدة: docs/design/specs/V2_PURCHASE_INVOICES.md وV2_PAYMENTS.md، docs/implementation/v2_purchasing_invoices/{field-coverage,integration-impact}.md وv2_payments/{field-coverage,integration-impact}.md.
- قبول المالك المتبقي: JWT للأدوار السبعة، ERP16 لكل RPC كتابة، الفترة المغلقة، العكس، المخزون والمتوسط والقيود؛ الروابط إلى A ما زالت معلقة. B4–B11 لم تبدأ.


## 14. B2 — تصحيح عقد المسودة والقائمة قبل واجهة الإنتاج

- تفريق البنود الجديدة والمتغيرة والمحذوفة بالمعرف؛ لا حذف جماعي لجميع البنود عند التعديل. رفض إدراج معرف بند موجود في فاتورة جديدة أو خارجة عن المسودة. الحفاظ على tax_rate_id.
- INSERT رأس الفاتورة يعتمد default DRAFT الموثق؛ PATCH لا يرسل doc_status، ويحصر الرأس بـ DRAFT. تعديل البنود المتغيرة أولاً، إدراج الجديد دفعة واحدة ثم حذف المحذوف وحده. فشل أي خطوة بعد رأس التعديل أو فشل تعويض رأس جديد ينتج PurchaseInvoiceSaveFailure مع معرف المستند ونسخة خادمية معادة القراءة إذا توفرت؛ لا نجاح صامت. فشل قراءة الإجماليات بعد الحفظ يحتاج إعادة تحميل. UI لم تُربط بعد.
- قائمة: مرشحا doc_status وpayment_status مستقلان، بحث رقم المورد ومعرف النظام الصحيح مع PostgrestValue، SortCriteria، فلترة تاريخ في الخادم. اختيار سعر معتمد يشمل كامل تاريخ المستند، ويستعيد مصدره. إضافة default currency + payment_terms_days للمورد بدلاً من الاقتصار على العملة.
- اختبارات fake API لحماية المرحّل، التعويض، reload الجزئي ونتيجته typed، وعدم مسح البنود غير المتغيرة؛ اختبارات diff، query، defaults. يظل التحقق مرهوناً بـ CI للـSHA الجديد.
- الملفات: purchasing/invoices/domain, data, presentation/cubit, localization؛ test/features/purchasing/{purchase_invoice_line_changes_test,purchase_invoice_query_parameters_test,purchase_invoice_save_test,purchase_supplier_defaults_test}.dart.
- B2 **جزئي**: لا تزال شاشة القائمة والمحرر والتفاصيل، صلاحيات العرض/الترحيل، lookups، معاينة Money rounding، تأكيد واختبارات الدفع عند الاستلام، DI/router، روابط المخزون، اختبارات الواجهة وREST/JWT مفتوحة. لا يبدأ B4 حتى إغلاق المرحلتين B2/B3.
- B3 فجوات الحفظ والتخصيص والتصفية والسبب من التدقيق السابق مفتوحة. لا migrations أو تعديل بيانات، لا تغيير workflow أو A.


## 15. نقطة تفتيش جزئية B2 — 2026-12-19

- SHA `d88f641392aa02cd0e3df44a0e12020d9a1306d5`: [Flutter CI #13190](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50438226170) SUCCESS: Analyze + جميع shards 0/5–4/5 + CI gate. Targeted skipped. [تعليق PR](https://github.com/AhmadKabawa/my_accounting_software/pull/250#issuecomment-7860234318).
- تحقق base مجدداً: behind=0 عن vscode. لا يبدأ B3/B4 كمرحلة جديدة قبل إغلاق B2. لا يعد هذا الرأس اكتمالاً للمرحلة.

### دفعة تحرير الفاتورة (CI جديد مطلوب)

- Core B1: منع إعادة تفعيل خلية غير موجودة في VariantMatrixEntry؛ اختبار وتحديث CORE_MAP وCORE_USAGE وCORE_TEST_COVERAGE في commit مستقل.
- B2: PurchaseInvoiceAccess من get_my_access فقط — قراءة وعمليات الفرع، إخفاء المستودعات DAMAGED/RETURNS والمركزي دون الصلاحية، fail-closed. القراءات الخاصة بالميزة: مورد/منتج/متغير فعال وعملة ومستودع وحساب مالي، مسح barcode فعال إلى variant فعال، باستخدام عقود الجداول وv_variant_attributes المكتوبة؛ لا ادعاء تحقق REST/RLS.
- PurchaseInvoiceEditorCubit: حفظ وتحرير من خلال repository، مراجعة إلزامية بعد فشل جزئي، ربط خطأ الترحيل/النقل بإعادة تحميل الحالة من الخادم، لا إعادة ترحيل عمياء. الترحيل الآجل في هذه الدفعة فقط؛ الدفع عند الاستلام ما زال مفتوحاً. ListCubit يحمي القراءة والحذف من snapshot، وتسجيل DI للقراءات والمحرر والقائمة.
- PurchaseVariantMatrix تربط منتجاً ومستودعاً بالمتغيرات الفعالة فقط؛ تحافظ على معرفات البنود وتزيد المعدود بالمسح. PurchaseInvoicePreview تستخدم تقريب كل عملة عبر Money، لا متوسط تكلفة. الإجماليات الملزمة من الخادم.
- اختبارات جديدة: purchase_invoice_access, purchase_invoice_reference, purchase_invoice_editor_cubit, purchase_variant_matrix, purchase_invoice_preview, purchase_invoices_list_cubit؛ المورد بشروط استحقاق nullable. CI للدفعة الجديدة لم يتحقق وقت الكتابة.
- ما بقي: شاشات القائمة والتحرير والتفاصيل ومساراتها، عرض الأخطاء المترجمة وreadOnly والمقاسات والاتجاه/الثيم، تعيين صلاحيات الكلفة، ربط وسيلة الدفع وحفظ/ترحيل الدفعة وإعادة المحاولة دون إعادة شراء، الروابط إلى A وINV. B-70..73 ما زالت مفتوحة. B3–B11 غير مكتملة؛ قبول المالك وREST/JWT/RLS NOT_VERIFIED (الأدوار السبعة، ERP16، الفترة المغلقة، العكس، تطابق المخزون ومتوسط التكلفة والقيود). لا migrations ولا تعديل A.

- دورة إصلاح 1 للدفعة: الرأس `e15a9b74b89b788765860780c6d801390e3fe9cd`، [run #50439044873](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50439044873) فشل Analyze: `purchase_invoice_model.dart:42–43` (non_bool_condition / missing_identifier / expected_token) في ternary nullable. فصلنا استخراج company/party/code عن الشرط وأضفنا اختباراً للبدائل الثلاثة. لا ادعاء أخضر حتى اكتمال التشغيل التالي.
- تمت قراءة سجلات جميع shards 0/5–4/5؛ فشل تحميل purchase_invoice_save_test وpurchase_invoice_model_test في كل shard بسبب خطأ الترجمة نفسه. لم تظهر إخفاقات اختبار أخرى في سجلات هذه الجولة. التصحيح مخصص لهذا السبب فقط، ولن تتداخل معه دفعات واجهة جديدة.

## 16. نقطة تفتيش جزئية B2 — عرض فواتير الشراء

- [Flutter CI #13256](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50439758867)، SHA `a24de081c35fe2f95d514279dce3fd750f36c7c6`: SUCCESS؛ Analyze وshards الخمسة وCI gate. [تعليق نقطة التفتيش](https://github.com/AhmadKabawa/my_accounting_software/pull/250#issuecomment-7860480577).
- رأس vscode وقت التحقق `fc8f2d9ba450d849842f5a1b58160ef0b8be990f`؛ behind=0. راجعت حالة A من فرعه؛ لا تعديل على ملكيته.
- هذه الدفعة: شراء/فواتير — مسارا القائمة والتفاصيل، نقطة دخول في الشريط الجانبي مشروطة بـ purchasing.view، القائمة عبر CrudListScreen ببحث وترقيم وفرز خادمي وفلاتر حالة المستند والدفع والفرع والفترة. التفاصيل تعرض رأس الفاتورة والبنود وStatusStepper ومجاميع مخزنة من الخادم بعملة المستند والأساسية؛ بيانات تقريب العملة من المصدر، لا تحويل جديد ولا متوسط تكلفة. سعر السطر بيانات مستندية وفق I-05. عند غياب بيانات عملة العرض يظهر مفتاح noValue.
- الملفات: purchasing/invoices/presentation/{pages,routing,widgets,purchase_invoices_list_config.dart,localization}، data/domain لإسقاط بيانات العملة، إضافة إلى نهاية route_registry وapp_go_router وdestinations. الاختبارات: تحديث fake API، إضافة 16 حالات Widget مستقلة لرؤية تفاصيل الفاتورة (360/600/900/1200 × RTL/LTR × فاتح/داكن)، لم تُتحقق بعد على CI.
- قرارات اتخاذها: عرض معرف النظام بدلاً من اختراع رقم مستند غير متوفر (S77/B-70)، منع فتح مسارات تحرير غير جاهزة، إتاحة المسارين للقراءة فقط لحين ربط المحرر. لا أزرار وهمية. ترتيب فروع النافذة يجعل الشراء مؤقتاً index 5، ويُراجع التكامل مع A في B11.
- مفتوح B2: اختيار المورد المرقّم في الفلتر، نموذج new/edit/duplicate (رأس/بنود/الباركود/المصفوفة)، تأكيد الترحيل، الدفع أثناء الاستلام وإعادة المحاولة، الحذف، روابط الحركة والمورد والحساب، اختبارات القائمة/المحرر الكاملة. لا ادعاء اكتمال B2. B3–B11 مفتوحة كما سبق؛ B-70..73 معلقة.
- NOT_VERIFIED: CI للرأس الجديد سيُسجل بعد انتهائه؛ REST/JWT/RLS، اختبار الأدوار السبعة وERP16 لكل كتابة، الفترة المغلقة، العكس، مطابقة الحركات والمتوسط والقيود من قبول المالك. لا تطبيق migrations.

- دورة إصلاح 1 لدفعة القراءة: SHA `be826c0b603a6a047e1de130895e5423364ae958`، [Flutter CI #13278](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50441179701). فشل Analyze في `purchase_invoices_list_config.dart:101–160` بسبب استنتاج نوع الصف كـ nullable (`unchecked_use_of_nullable_value`، 18 خطأ). ثبتنا الأنواع العامة لـ CrudDataSection وDataTableColumn وCrudSortConfig ومعاملات builder بصورة صريحة. لا ادعاء أخضر حتى CI التالي؛ لا إضافة ميزات في commit الإصلاح.
