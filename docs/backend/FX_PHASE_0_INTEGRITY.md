## FX Phase 0 — Transaction-time exchange-rate integrity (implemented on test project; SQL verified; REST/JWT/CI open)

- **Scope:** resolve all operational FX values from the latest approved quote available at the document timestamp; validate client-supplied values at 8-decimal wire precision and persist the full database rate. The base currency is exactly \`1\`.
- **Historical rates:** manual source insertion requires \`fx.rate.manual\`; non-manual sources and approval/stop require \`fx.rate.manage\`. Migration 49 makes saved exchange-rate rows append-only: no update to pair, rate, date, source or note, and no delete. A new row is required for a correction.
- **Purchase invoices:** migration 48 removes the database default \`1\`, adds reason/reference/user audit columns, \`get_purchase_fx_rate\` (invoice-local end-of-day quote), and a guarded manual override limited by \`FX_MAX_DEVIATION_PERCENT\`. \`FX_MAX_AGE_HOURS\` returns a stale warning. Flutter now reads the RPC, disables manual rate entry without \`fx.rate.manual\`, requires a reason for a changed quote, and persists only the reason; reference metadata is server-owned.
- **Timestamped transactions:** migration 50 adds \`get_fx_rate(currency, timestamp, branch)\` for payment lines and other timestamped operations. Payment quote loading now uses that RPC and passes the same UTC timestamp used by the payment draft.
- **Guards:** sales header/line, expense, purchase invoice, payment line/allocation and money-transfer guards enforce the document timestamp and currency direction. \`post_payment_core\` uses currency-aware rounding tolerance. The internal \`erp.post_journal\` primitive is no longer directly executable by API roles.
- **Configuration:** global seeds are \`FX_MAX_DEVIATION_PERCENT=2\` and \`FX_MAX_AGE_HOURS=24\`; branch/user overrides are read through \`erp.get_setting\`.
- **Files:** migrations and rollbacks 48–52 plus SQL acceptance script are under \`pending_migrations/\`. The acceptance script ran successfully on test project \`mgtkjmkaydqrugvhplci\` inside a rollback transaction; it covers rate ordering, stale quotes, RLS permissions, immutable rows, purchase overrides, sales/expense/payment guards, large cross-currency amounts, transfers, and preservation of purchase invoice 28.
- **Rollback order:** apply rollback scripts in descending order: 52 → 51 → 50 → 49 → 48.
- **Legacy draft:** purchase invoice 28 remains unchanged (saved rate 140); the acceptance test verifies that the current resolver rejects that saved rate at posting. A permitted user must review/correct the draft before it can be posted; the migration does not rewrite it.
- **Not yet verified:** real PostgREST HTTP/JWT role matrix, Flutter format/analyze/tests and CI, browser/desktop/mobile UI, and a production rollout. No production migration or operational invoice/payment was changed. Run the SQL acceptance script after migrations 48–52 on the target test environment before any production deployment.


### قرارات تحتاج اعتماد مالك المالية (FX-01)

1. **حد الانحراف الافتراضي 2% وعمر السعر 24 ساعة.** التوصية: إبقاؤهما كقيم عامة ابتدائية قابلة للتجاوز على مستوى الفرع/المستخدم. يلزم تأكيدهما من مالك المالية قبل الإنتاج.
2. **السعر المتقادم تحذير وليس منعاً تلقائياً.** التوصية: السماح بالحفظ بالسعر المعتمد التاريخي مع إظهار التحذير؛ وأي تجاوز له يتطلب صلاحية \`fx.rate.manual\` وسبباً ويبقى ضمن حد الانحراف. إذا لم يوجد سعر معتمد عند التاريخ، يمنع الحفظ حتى إضافة واعتماد سعر.
3. **نطاق السعر اليدوي.** التوصية: يقتصر في Phase 0 على مسودة فاتورة الشراء؛ أسعار المبيعات والمصروفات والدفعات تُحل من السعر المعتمد عند timestamp العملية، والتحويل النقدي يستمد نسبته من المبلغين.

تظل هذه القرارات موسومة «تحتاج اعتماداً»؛ لا تغيّرها الواجهة ولا ترفع الحدود تلقائياً.
