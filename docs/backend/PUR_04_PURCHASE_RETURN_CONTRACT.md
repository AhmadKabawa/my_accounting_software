# PUR-04 — purchase return draft
Applied on test: migration 61, SQL tested; REST/JWT unverified. [Registered SQL](applied_migrations/2026-12-28/migrations/61_purchase_return_draft.sql).
`save_purchase_return_draft(p_return_id bigint,p_header jsonb,p_items jsonb)` requires both `purchasing.return` and `costs.view`. SECURITY INVOKER reads `id, quantity` into a record and joins `public.v_purchase_items_costs` for unit_cost/total_cost calculation, never direct cost SELECT on purchase_invoice_items. The view enforces cost and branch scope. The same RPC handles refund link validation.
- ERP22: PURCHASE_RETURN_VERSION_CONFLICT in **message** (not details).
- ERP03 / DOC_ITEMS_LOCKED: locked return or existing refund.
- ERP18 / DOC_LINK_MISMATCH: original invoice/refund allocation mismatch.
- Do not fetch sensitive return line cost without costs.view. Fail closed on save without both permissions.
- Remaining PUR-04 issues: [discount posting, incomplete refund recovery, stock and summaries](applied_migrations/2026-12-28/reports/61_purchase_return_backend_requests.md). No REST/JWT closure.

فحص صلاحية الأعمدة: authenticated لا يملك SELECT على purchase_return_items.unit_cost أو total_cost حتى مع costs.view؛ لا يوجد return-cost view. تفاصيل المرتجع لا تطلبهما لأي دور ولا تستنتج التكلفة التاريخية من الفاتورة. المطلوب عرض تكلفة مرتجع scoped منفصل. قراءة تكلفة الفاتورة الأصلية تمر عبر v_purchase_items_costs فقط.
