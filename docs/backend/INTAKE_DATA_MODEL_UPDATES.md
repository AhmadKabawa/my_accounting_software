# تحديثات نموذج بيانات Intake

## 24) دفعة Intake backend — 2026-12-19 (A-76، B-75، B-73، B-71)

هذه مطابقة جزئية للقاعدة الاختبارية `mgtkjmkaydqrugvhplci`، لا تصدير كل المخطط. أرقام versions كما هي في سجل migrations (UTC). سجل الملفات الأصلية والاختبارات في [applied_migrations/2026-12-19/README.md](applied_migrations/2026-12-19/README.md).

| version | migration | الأثر |
|---|---|---|
| 20261219230022 | a76_01_branch_scoped_party_ledger | SELECT scope للقيود + helper + view بالفرع + comments |
| 20261220004030 | b75_01_save_party_role | RPC حفظ طرف/دور/عناوين + مساعدات تحقق + ERP33 |
| 20261220004325 | b73_01_document_purchase_invoice_totals_contract | COMMENT فقط؛ لا تعديل جسم post_purchase_invoice |
| 20261220023838 | b71_01_block_direct_status_transitions | default DRAFT للدفع، 4 triggers، تقييد EXECUTE للمساعد |

- A-76: المساعد يشتق SOURCE_TYPE من SALE/SALES_RETURN/PURCHASE/PURCHASE_RETURN/PAYMENT إلى فرع المستند؛ يتحقق من auth.uid وصلاحية قراءة الذمم. NULL للقيد العام، -1 عند مصدر معروف مفقود/بلا فرع أو عدم صلاحية. من قراءة SQL الحية: ELSE NULL أيضاً لأي source_type غير معروف، ولا CHECK مخصص لهذا الحقل؛ البيانات الحية الحالية تحتوي الأنواع المعروفة فقط. عند إضافة نوع مستقبلي يلزم اشتقاقه وفحص نطاقه قبل اعتماده. لا دعوى أن النوع المجهول محجوب.
- B-75: RLS قائمة؛ parties.manage للحفظ الكامل، purchasing.create لدور SUPPLIER لطرف موجود ومرئي دون تعديل party أو عنوان. لا حذف العناوين؛ مفتاح متوقع اختياري للطرف/الدور (ms)، advisory lock لنفس الطرف؛ خطأ ERP33. لا EXECUTE لـanon، service_role يحتفظ بمنح default privileges.
- B-73: صافي البنود قبل خصم الرأس هو subtotal. لا تغيير منطق مالي؛ قرار قبول فرق التقريب ≤0.0001 × الكمية لكل بند. بيانات الكلفة الفعلية من stock_movements لا total_cost وحده.
- B-71: حماية كل تغيير حالة فعلي خارج سياق postgres + sys_active؛ لا تعديل أي RPC مالية أو stock_adjustments. لا دالة عكس مرتجع شراء مرحّل. حفظ مسودات B-70 لاحقاً متوافق.
- فُحصت بنيوياً: السجل الأربعة، p_read، view INVOKER، توقيع/ACL save_party_role، ERP33 (عدد error_codes الحي 33)، تعليق subtotal، default payments وأربعة triggers. اختبارات الفريق: A-76 حالات الفروع؛ B-75 23/23؛ B-73 5/5؛ B-71 119/119، كلها SQL مُحاكى مع rollback. **غير متحقَّق REST/JWT** أو تنافس حقيقي لـB-75. لا تطبيق جديد لهذه SQL من فرع التوثيق.


## 25) متابعة B2/B-71 — 2026-12-20

هذه متابعة جزئية مبنية على قراءة سجل migrations وتعريفات الدوال والمشغلات في مشروع الاختبار `mgtkjmkaydqrugvhplci`. ملف SQL المؤرشف [snapshot](applied_migrations/2026-12-20/migrations/b2_backend_contract_deployed_snapshot.sql) هو تعريفات ما بعد التطبيق، وليس ادعاءً بأنه النص الأصلي الحرفي لكل migration.

| version | migration | الأثر |
|---|---|---|
| 20261220223606 | b2_purchase_invoice_atomic_save_and_guards | `save_purchase_invoice_draft`، شرط تكلفة موجبة في `post_opening_stock`، وحارس المستودع لبند الشراء |
| 20261220223616 | b2_fix_save_draft_keep_new_items | إصلاح حفظ معرفات البنود الجديدة أثناء عملية الحفظ الذرية |
| 20261220223742 | b71_harden_protect_posted_children_invoker | تقوية `protect_posted_children` بشرط الدور الفعلي postgres والسياق الموثوق |

- **B-70:** `public.save_purchase_invoice_draft(p_invoice_id bigint, p_header jsonb, p_items jsonb)` تحفظ الرأس والبنود في معاملة واحدة. الإنشاء يستخدم null؛ التعديل يرسل كل البنود: id لتحديث بند قائم، وبلا id لإدراج بند جديد؛ البنود القائمة المحذوفة من الحمولة تُحذف. RPC تحسب subtotal/tax/total_amount/total_cost ولا تقبل الحقول المحسوبة من العميل. التغطية الحالية لفواتير الشراء فقط، ولا تغلق حفظ بقية مستندات B.
- **B-71:** `erp.protect_posted_children()` تشترط `current_user='postgres'` و`erp.sys_active()` معاً. الكتالوج يثبت تسعة triggers على `journal_entry_lines`, `payment_allocations`, `payment_lines`, `purchase_invoice_items`, `purchase_return_items`, `sale_items`, `sales_return_items`, `stock_adjustment_items`, `stock_transfer_items`. أُعيد اختبار فاتورة الشراء فقط؛ بقية المسارات تحتاج اختبارات منفصلة.
- **B-72:** `post_opening_stock` ترفض NULL والصفر والسالب (`v_cost <= 0`) بـERP22. أُعيد اختبار التكلفة الصفرية ورُفضت.
- **حارس المستودع:** `erp.guard_purchase_item_warehouse()` يرفض المستودع غير الفعال بـERP22 والمستودع ذي الفرع المختلف عن فرع الفاتورة بـERP16. المستودع ذو `branch_id IS NULL` يُعامل كمستودع عام. المشغّل على INSERT أو تغيير `warehouse_id/purchase_invoice_id`.
- **قيد مهم:** `purchase_invoice_items.ck_purchase_items` لا يزال يسمح بـ`unit_cost=0` في DML المباشر؛ RPC الذرية ترفضه. لا تستخدم Flutter مسار REST المباشر للبنود. منع كل الكتابات المباشرة ذات التكلفة الصفرية يحتاج قيداً/حارساً إضافياً إن كان المطلوب ضمان القاعدة لكل العملاء.
- **B-73:** subtotal صافي خصومات البنود، discount للرأس، tax مجموع tax_amount، total = subtotal - discount + tax. الخادم يرفض مجاميع العميل. `tax_amount` ما زال مدخلاً من العميل؛ الخادم يتحقق من عدم سلبيته وفعالية tax_rate_id ولا يعيد حسابه من معدل الضريبة لأن شمول الضريبة لم يُحسم.
- **التحقق:** SQL داخل معاملات rollback وفحص pg_catalog؛ لا طلب HTTP/PostgREST بجلسة JWT موقعة. الدفع بعد ترحيل الفاتورة وإعادة محاولة الدفع وحده غير متحقق. المشروع المذكور اختبار، ولا ادعاء عن الإنتاج.
