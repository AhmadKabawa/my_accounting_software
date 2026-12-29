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
