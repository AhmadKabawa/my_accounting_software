# INV-02 — transfer lifecycle

Route /inventory/transfers/:id. Composite document / entity detail. Ship and receive are separate transaction dialogs.
- Header: number, status, from/to, notes, request/approve/ship/receive timestamps and permitted actor names. No cancellation actor/date documented.
- Lines: requested/shipped/received/damaged/missing; cost view only with costs.view. No invented currency or actor name.
- Core: DetailPageTemplate, AppDetailFields, StatusStepper, AppButton, showTransactionDialog with EntityEditor, AppFieldShell, StickySummaryBar.
- Desktop: status + header -> lines -> audit and optional authorized costs; phone: stack same order, use cards.
- Primary: approve (DRAFT, approve permission on sender, known sufficient stock and lines), ship (APPROVED, transfer on sender), receive (IN_TRANSIT, transfer on receiver). Cancel secondary before shipping, confirmed delete for DRAFT only. Hide only for absent permission; disabled state reason otherwise.
- Shipping defaults requested; each 0..requested and total > 0. Warn no cancel after shipping.
- Receipt defaults received=shipped, damaged=missing=0 per line; validate equality for each row and require authorized active DAMAGED warehouse in receiver branch for damage.
- Dialogs: single body scroll, fixed footer with reconciliation, busy/dirty guard; phone fills safe viewport.
- Timeout: re-read before retry; uncertain outcomes require explicit review, never automatic retry. ERP errors localized.
- No generic duplication/reversal/post, allocation, print, attachment, or mutation on terminal records.
- Verify CI with fake network, responsive/dialog validation and permission matrix; no live REST/JWT/RLS.
