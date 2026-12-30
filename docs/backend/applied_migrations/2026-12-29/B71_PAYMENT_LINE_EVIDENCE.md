# B-71 Payment line protection evidence

The [SQL fixture](tests/b71_posted_payment_line_probe.sql) ran on `mgtkjmkaydqrugvhplci` on 2026-12-30. A branch-scoped actor with `finance.payments` and `owner.transactions` edited the line of a synthetic draft bank contribution and posted the voucher through `public.post_payment`. A normal update to the posted line by the same `authenticated` actor then returned ERP03. The voucher stayed posted and the draft line's original note persisted until the test transaction rolled back. The result was `B71_POSTED_PAYMENT_LINE_GUARD_PASS`.

The actor used simulated SQL claims. This adds one payment path to the earlier purchase-invoice evidence. The other seven posting paths and signed JWT/HTTP verification remain open.
