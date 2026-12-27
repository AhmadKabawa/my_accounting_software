# Cashier and sales history integration — 2026-12-27

Owner requested both final branches merge into main, after combined CI.

- Sources: `fix/pos-final-frontend` (`30f1db875be3`), `feat/sales-history-returns` (`9cda1e79f7a3d`); common main `562e40729dc4`.
- Preserve the cashier catalog, price/invoice currency, tabs, live balances and shared Party quick-create implementation. The sales branch's independent quick-create editor is superseded by the approved shared component with the same permission gate.
- Retain the sales branch's Core EntityEditor quantity/reason dialog with its keyboard/positive-quantity regression; preserve POS action sizing, icons and live notice. Retain all other POS tests and the sales history and return tests.
- Register all three sales routes in the screen registry; retain the cashier's original registry entry and the canonical documentation guards.
- The two independent migrations with prefix 59 already have distinct registered Supabase versions and names: `59_sales_history_returns` (20261227220214) then `59_pos_catalog_visibility` (20261227221042). Keep the deployed names and apply in recorded order. Do not reapply or renumber the deployed migrations. No new database write is required for this code merge.
- Source branch CI: [POS 52179812503](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52179812503), [sales 52179822120](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52179822120). Combined CI must pass before main is updated. No physical payment/printing device or real committed sale/return is needed for this merge verification.
