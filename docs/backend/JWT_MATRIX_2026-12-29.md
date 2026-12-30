# مصفوفة REST/JWT — 2026-12-29 (مرحلية)
مشروع الاختبار فقط `mgtkjmkaydqrugvhplci`. حساب MANAGER مؤقت غير SUPER_ADMIN: `t_jwt_b61_13c035d622@example.invalid`. Auth signup 400 بسبب نطاق example.invalid؛ أُنشئ fixture بواسطة إدارة قاعدة الاختبار، ثم password grant HTTP 200 من Auth وJWT حقيقي. PostgREST مباشرة من عميل HTTP، لا تشغيل SQL من CI. لا مفاتيح أو كلمات مرور أو JWT في المستودع. الأوقات UTC. جميع الطلبات الـ38 مطابقة؛ لا دليل لبقية العقود بعد.
| role | resource | operation / case | expected HTTP / SQLSTATE / details | actual HTTP / SQLSTATE / details | UTC | نتيجة |
|---|---|---|---|---|---|---|---|
| MANAGER | product_types | POST: fixture type A | 201 / — / — | 201 / — / — | 2026-12-29T03:48:46.230031+00:00 | PASS |
| MANAGER | product_types | POST: fixture type B | 201 / — / — | 201 / — / — | 2026-12-29T03:48:48.975651+00:00 | PASS |
| MANAGER | product_types | POST: fixture required type | 201 / — / — | 201 / — / — | 2026-12-29T03:48:51.654233+00:00 | PASS |
| MANAGER | attributes | POST: fixture attribute | 201 / — / — | 201 / — / — | 2026-12-29T03:48:54.036710+00:00 | PASS |
| MANAGER | product_type_attributes | POST: fixture attribute mapping | 201 / — / — | 201 / — / — | 2026-12-29T03:48:56.327601+00:00 | PASS |
| MANAGER | products | POST: fixture product variant | 201 / — / — | 201 / — / — | 2026-12-29T03:48:59.577560+00:00 | PASS |
| MANAGER | product_variants | POST: fixture variant | 201 / — / — | 201 / — / — | 2026-12-29T03:49:02.904419+00:00 | PASS |
| MANAGER | products | PATCH: variant lock | 400 / ERP28 / PRODUCT_TYPE_LOCKED | 400 / ERP28 / PRODUCT_TYPE_LOCKED | 2026-12-29T03:49:05.739082+00:00 | PASS |
| MANAGER | products | GET: variant lock leaves original type | 200 / — / — | 200 / — / — | 2026-12-29T03:49:08.475382+00:00 | PASS |
| MANAGER | products | POST: fixture product attribute | 201 / — / — | 201 / — / — | 2026-12-29T03:49:10.937945+00:00 | PASS |
| MANAGER | product_attribute_values | POST: fixture value | 201 / — / — | 201 / — / — | 2026-12-29T03:49:14.222559+00:00 | PASS |
| MANAGER | products | PATCH: attribute lock | 400 / ERP28 / PRODUCT_TYPE_LOCKED | 400 / ERP28 / PRODUCT_TYPE_LOCKED | 2026-12-29T03:49:18.087913+00:00 | PASS |
| MANAGER | products | GET: attribute lock leaves original type | 200 / — / — | 200 / — / — | 2026-12-29T03:49:22.144408+00:00 | PASS |
| MANAGER | products | POST: fixture product empty | 201 / — / — | 201 / — / — | 2026-12-29T03:49:24.781035+00:00 | PASS |
| MANAGER | products | PATCH: empty draft type change allowed | 200 / — / — | 200 / — / — | 2026-12-29T03:49:27.525506+00:00 | PASS |
| MANAGER | products | PATCH: publish missing required refused | 400 / ERP28 / REQUIRED_ATTRIBUTES_MISSING | 400 / ERP28 / REQUIRED_ATTRIBUTES_MISSING | 2026-12-29T03:49:30.321906+00:00 | PASS |
| MANAGER | products | GET: missing publish leaves draft | 200 / — / — | 200 / — / — | 2026-12-29T03:49:32.895646+00:00 | PASS |
| MANAGER | products | POST: fixture product published | 201 / — / — | 201 / — / — | 2026-12-29T03:49:35.232840+00:00 | PASS |
| MANAGER | products | PATCH: publish complete allowed | 200 / — / — | 200 / — / — | 2026-12-29T03:49:37.767884+00:00 | PASS |
| MANAGER | products | PATCH: published type change to missing required refused | 400 / ERP28 / REQUIRED_ATTRIBUTES_MISSING | 400 / ERP28 / REQUIRED_ATTRIBUTES_MISSING | 2026-12-29T03:49:40.109184+00:00 | PASS |
| MANAGER | products | GET: published denied change leaves original type | 200 / — / — | 200 / — / — | 2026-12-29T03:49:43.100862+00:00 | PASS |
| MANAGER | products | PATCH: published complete type change allowed | 200 / — / — | 200 / — / — | 2026-12-29T03:49:45.580711+00:00 | PASS |
| MANAGER | products | POST: fixture product draft | 201 / — / — | 201 / — / — | 2026-12-29T03:49:47.880391+00:00 | PASS |
| MANAGER | products | PATCH: valid draft type change allowed | 200 / — / — | 200 / — / — | 2026-12-29T03:49:50.802268+00:00 | PASS |
| MANAGER | option_sets | POST: fixture option set | 201 / — / — | 201 / — / — | 2026-12-29T03:49:53.400326+00:00 | PASS |
| MANAGER | options | POST: fixture option | 201 / — / — | 201 / — / — | 2026-12-29T03:49:55.914992+00:00 | PASS |
| MANAGER | product_type_option_sets | POST: fixture option mapping | 201 / — / — | 201 / — / — | 2026-12-29T03:49:59.168158+00:00 | PASS |
| MANAGER | products | POST: fixture product option | 201 / — / — | 201 / — / — | 2026-12-29T03:50:02.558034+00:00 | PASS |
| MANAGER | product_option_values | POST: fixture option value | 201 / — / — | 201 / — / — | 2026-12-29T03:50:08.074242+00:00 | PASS |
| MANAGER | products | PATCH: option value lock | 400 / ERP28 / PRODUCT_TYPE_LOCKED | 400 / ERP28 / PRODUCT_TYPE_LOCKED | 2026-12-29T03:50:10.302032+00:00 | PASS |
| MANAGER | products | GET: option lock leaves original type | 200 / — / — | 200 / — / — | 2026-12-29T03:50:13.045368+00:00 | PASS |
| MANAGER | products | POST: fixture product value | 201 / — / — | 201 / — / — | 2026-12-29T03:50:15.576137+00:00 | PASS |
| MANAGER | product_attribute_values | POST: fixture required value | 201 / — / — | 201 / — / — | 2026-12-29T03:50:18.466463+00:00 | PASS |
| MANAGER | products | PATCH: publish with required attribute allowed | 200 / — / — | 200 / — / — | 2026-12-29T03:50:21.695543+00:00 | PASS |
| MANAGER | product_attribute_values | PATCH: published value edit existing behaviour | 200 / — / — | 200 / — / — | 2026-12-29T03:50:24.079451+00:00 | PASS |
| MANAGER | product_attribute_values | DELETE: published required value delete existing behaviour | 200 / — / — | 200 / — / — | 2026-12-29T03:50:26.960535+00:00 | PASS |
| MANAGER | products | GET: published remains published after required delete | 200 / — / — | 200 / — / — | 2026-12-29T03:50:29.298414+00:00 | PASS |
| MANAGER | rpc/product_missing_required | POST: public missing required RPC reports removed value | 200 / — / — | 200 / — / — | 2026-12-29T03:50:31.576792+00:00 | PASS |
  
**Cleanup:** Auth logout HTTP 204. ملف [التنظيف](applied_migrations/2026-12-29/tests/93_b61_rest_cleanup.sql) نُفذ فقط على fixture المحدد؛ `auth_removed=true,user_removed=true,products_removed=true,audit_guard_enabled=true`. منع FK حذف الحساب قبل تنظيف audit الخاص بنفس UUID الاصطناعي؛ تم تعطيل trigger الإلحاق مؤقتاً داخل معاملة وإعادته، ولم تُمس سجلات مستخدمين آخرين.

## PUR-04 (migration 94), signed JWT — 53/53 PASS
Actual Auth login 200 for four ephemeral actors, not SQL claim injection. Requests independent and scoped to test project, no credentials in repo. Paired concurrent return posting checked together: exactly one success, one ERP22 while both had sufficient stock. Both HTTP requests overlapped 2.549s. See [contract and cleanup](applied_migrations/2026-12-29/94_PUR04_CONTRACT.md).

| Actor | Resource | Operation | Expected HTTP / SQLSTATE | Actual HTTP / SQLSTATE | Result | UTC |
|---|---|---|---|---|---|---|
| manager | `rpc/save_purchase_return_draft` | POST: transaction rollback capability probe | 200 | 200 | PASS | 2026-12-29T04:05:48.967437+00:00 |
| manager | `purchase_returns` | GET: probe persisted state | 200 | 200 | PASS | 2026-12-29T04:05:51.786798+00:00 |
| manager | `rpc/save_purchase_return_draft` | POST: create cash return draft | 200 | 200 | PASS | 2026-12-29T04:05:54.421108+00:00 |
| manager | `rpc/purchase_return_quote` | POST: scoped amount quote | 200 | 200 | PASS | 2026-12-29T04:05:57.202237+00:00 |
| manager | `rpc/purchase_return_stock_available` | POST: stock availability | 200 | 200 | PASS | 2026-12-29T04:06:00.722635+00:00 |
| manager | `rpc/get_or_create_purchase_return_refund_draft` | POST: reserve refund draft before allocation | 200 | 200 | PASS | 2026-12-29T04:06:04.461168+00:00 |
| manager | `rpc/get_or_create_purchase_return_refund_draft` | POST: recover same unallocated refund draft | 200 | 200 | PASS | 2026-12-29T04:06:06.993343+00:00 |
| manager | `payment_allocations` | GET: verify incomplete draft has no allocation | 200 | 200 | PASS | 2026-12-29T04:06:09.772991+00:00 |
| manager | `rpc/post_purchase_return` | POST: return posting without posted refund refused | 400 / ERP18 | 400 / ERP18 | PASS | 2026-12-29T04:06:12.497671+00:00 |
| manager | `rpc/purchase_return_totals` | POST: branch posted totals | 200 | 200 | PASS | 2026-12-29T04:06:14.871858+00:00 |
| no_inventory | `rpc/purchase_return_quote` | POST: quote without inventory permission | 200 | 200 | PASS | 2026-12-29T04:06:17.683451+00:00 |
| no_inventory | `rpc/purchase_return_stock_available` | POST: stock available without inventory.view | 200 | 200 | PASS | 2026-12-29T04:06:20.280747+00:00 |
| no_inventory | `rpc/get_or_create_purchase_return_refund_draft` | POST: refund create without finance.payments denied | 400 / ERP16 | 400 / ERP16 (finance.payments) | PASS | 2026-12-29T04:06:23.119631+00:00 |
| no_cost | `rpc/purchase_return_stock_available` | POST: stock boolean with no costs.view | 200 | 200 | PASS | 2026-12-29T04:06:25.715467+00:00 |
| no_cost | `rpc/purchase_return_quote` | POST: quote denied without costs.view | 400 / ERP16 | 400 / ERP16 (costs.view) | PASS | 2026-12-29T04:06:28.474601+00:00 |
| no_cost | `rpc/post_purchase_return` | POST: post denied without costs.view | 400 / ERP16 | 400 / ERP16 (costs.view) | PASS | 2026-12-29T04:06:31.479475+00:00 |
| no_cost | `rpc/get_or_create_purchase_return_refund_draft` | POST: refund draft denied without costs.view | 400 / ERP16 | 400 / ERP16 (costs.view) | PASS | 2026-12-29T04:06:33.878731+00:00 |
| no_cost | `rpc/purchase_return_totals` | POST: totals denied without costs.view | 400 / ERP16 | 400 / ERP16 (costs.view) | PASS | 2026-12-29T04:06:36.851032+00:00 |
| limited | `rpc/purchase_return_quote` | POST: other branch denied purchase_return_quote | 400 / ERP16 | 400 / ERP16 (branch_id=1) | PASS | 2026-12-29T04:06:39.787510+00:00 |
| limited | `rpc/purchase_return_stock_available` | POST: other branch denied purchase_return_stock_available | 400 / ERP16 | 400 / ERP16 (branch_id=1) | PASS | 2026-12-29T04:06:42.682233+00:00 |
| limited | `rpc/get_or_create_purchase_return_refund_draft` | POST: other branch denied get_or_create_purchase_return_refund_draft | 400 / ERP16 | 400 / ERP16 (branch_id=1) | PASS | 2026-12-29T04:06:45.470299+00:00 |
| limited | `rpc/post_purchase_return` | POST: other branch denied post_purchase_return | 400 / ERP16 | 400 / ERP16 (branch_id=1) | PASS | 2026-12-29T04:06:50.234727+00:00 |
| limited | `rpc/purchase_return_totals` | POST: other branch totals denied | 400 / ERP16 | 400 / ERP16 | PASS | 2026-12-29T04:06:53.171599+00:00 |
| manager | `product_types` | POST: synthetic product type | 201 | 201 | PASS | 2026-12-29T04:07:02.430386+00:00 |
| manager | `products` | POST: synthetic product | 201 | 201 | PASS | 2026-12-29T04:07:07.076727+00:00 |
| manager | `product_variants` | POST: synthetic variant | 201 | 201 | PASS | 2026-12-29T04:07:09.525138+00:00 |
| manager | `parties` | POST: synthetic supplier party | 201 | 201 | PASS | 2026-12-29T04:07:12.297036+00:00 |
| manager | `suppliers` | POST: synthetic supplier | 201 | 201 | PASS | 2026-12-29T04:07:15.066927+00:00 |
| manager | `purchase_invoices` | POST: synthetic invoice discount | 201 | 201 | PASS | 2026-12-29T04:07:18.111500+00:00 |
| manager | `purchase_invoice_items` | POST: synthetic invoice line discount | 201 | 201 | PASS | 2026-12-29T04:07:21.023736+00:00 |
| manager | `rpc/post_purchase_invoice` | POST: post synthetic invoice discount | 200 | 200 | PASS | 2026-12-29T04:07:23.988081+00:00 |
| manager | `purchase_invoices` | POST: synthetic invoice extra_stock | 201 | 201 | PASS | 2026-12-29T04:07:26.782199+00:00 |
| manager | `purchase_invoice_items` | POST: synthetic invoice line extra_stock | 201 | 201 | PASS | 2026-12-29T04:07:29.937342+00:00 |
| manager | `rpc/post_purchase_invoice` | POST: post synthetic invoice extra_stock | 200 | 200 | PASS | 2026-12-29T04:07:32.923613+00:00 |
| manager | `rpc/save_purchase_return_draft` | POST: create isolated return cash | 200 | 200 | PASS | 2026-12-29T04:07:35.753161+00:00 |
| manager | `rpc/purchase_return_quote` | POST: discount plus tax quote | 200 | 200 | PASS | 2026-12-29T04:07:38.308459+00:00 |
| manager | `rpc/get_or_create_purchase_return_refund_draft` | POST: isolated supplier refund reservation | 200 | 200 | PASS | 2026-12-29T04:07:40.990915+00:00 |
| manager | `payment_lines` | POST: isolated supplier refund line | 201 | 201 | PASS | 2026-12-29T04:07:44.212855+00:00 |
| manager | `payment_allocations` | POST: refund allocation with deliberate delta | 201 | 201 | PASS | 2026-12-29T04:07:46.810624+00:00 |
| manager | `rpc/post_payment` | POST: refund mismatch 0.0001 rejected | 400 / ERP22 | 400 / ERP22 (PUR04_REFUND_AMOUNT_MISMATCH) | PASS | 2026-12-29T04:07:49.757185+00:00 |
| manager | `payment_allocations` | PATCH: correct refund allocation to exact quote | 200 | 200 | PASS | 2026-12-29T04:07:52.131050+00:00 |
| manager | `rpc/post_payment` | POST: post exact isolated supplier refund | 200 | 200 | PASS | 2026-12-29T04:07:54.653743+00:00 |
| manager | `rpc/save_purchase_return_draft` | POST: link exact posted refund to return | 200 | 200 | PASS | 2026-12-29T04:07:57.875785+00:00 |
| manager | `rpc/post_purchase_return` | POST: post isolated discounted cash return | 200 | 200 | PASS | 2026-12-29T04:08:00.517928+00:00 |
| manager | `payments` | POST: second refund draft fixture | 201 | 201 | PASS | 2026-12-29T04:08:03.455052+00:00 |
| manager | `payment_lines` | POST: second refund line fixture | 201 | 201 | PASS | 2026-12-29T04:08:06.600726+00:00 |
| manager | `payment_allocations` | POST: second allocation against posted return rejected | 400 / ERP18 | 400 / ERP18 | PASS | 2026-12-29T04:08:09.696038+00:00 |
| manager | `rpc/save_purchase_return_draft` | POST: create isolated return race_a | 200 | 200 | PASS | 2026-12-29T04:08:12.983868+00:00 |
| manager | `rpc/save_purchase_return_draft` | POST: create isolated return race_b | 200 | 200 | PASS | 2026-12-29T04:08:16.049256+00:00 |
| manager | `rpc/purchase_return_stock_available` | POST: concurrent candidate stock sufficient | 200 | 200 | PASS | 2026-12-29T04:08:19.884638+00:00 |
| manager | `rpc/purchase_return_stock_available` | POST: concurrent candidate stock sufficient | 200 | 200 | PASS | 2026-12-29T04:08:23.193041+00:00 |
| manager | `rpc/post_purchase_return` | POST: concurrent return posting 51 | one 200; other 400/ERP22 (paired) | 200 | PASS | 2026-12-29T04:08:25.748903+00:00 |
| manager | `rpc/post_purchase_return` | POST: concurrent return posting 52 | one 200; other 400/ERP22 (paired) | 400 / ERP22 (PUR04_RETURN_QUANTITY_EXCEEDED) | PASS | 2026-12-29T04:08:26.184777+00:00 |
