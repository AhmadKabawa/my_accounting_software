# CAT-10 — owner visual verification
Use isolated test deployment only. Default builds leave PRODUCT_WORK_PANEL, PRODUCT_ROLLUPS, PRODUCT_ACTIVITY and MARKET_COST_AVAILABLE disabled. For QA only, run an isolated build with `--dart-define=PRODUCT_WORK_PANEL=true --dart-define=PRODUCT_WORK_PANEL_ALL_ROLES=true --dart-define=PRODUCT_ROLLUPS=true --dart-define=PRODUCT_ACTIVITY=true`. Keep MARKET_COST_AVAILABLE false. B5 limited-branch fixture is still required; do not activate for operational users.

For every available surface check 360, 600, 900, 1200 logical px × Arabic RTL/English LTR × light/dark. Use the actual pane width, not the browser width alone. Check narrow desktop sidebar, text scaling, long product names, keyboard navigation, scroll and touch targets. Capture screenshots for any failure with width, language, theme, role and flags. No production data or secrets in images.

| Surface | Expected | Current limitation |
|---|---|---|
| Product list | Identity before measures, max two lines and +N; quick action menu; dock only when minimum content and panel widths fit, otherwise sheet; close returns same filter/page; expansion requests a single product | Per-variant metric grid and display currency lookup pending |
| Purchase document | Same invoice header/totals; product grouped line, authorized purchase cost, scope action; expand preserves original persisted variant/warehouse lines; unknown product ID stays separate | Actual draft matrix editor, cost reference and context action pending |
| Cost history | One independently paged server batch per product, legacy unbatched event independent; date and product ID filter; mixed old/new values not misrepresented; history opens read-only | Human-readable names/scope and exact selected-event focus pending |
| Cost list | Existing raw SKU view while migration pending; cost action opens scoped overlay, no navigation | Product-first cost list pending |
| Variants/add wizard | Check no guessed cost/price, no forced publication; failure leaves a draft | Inheritance and unified post-generation step pending |
| Product summary/prices/rules | Verify existing displays preserved; no raw-list regression | Grouped views pending |
| Barcode/status/unit | Read-only panel, scope and view permissions; no unauthorized action | Scoped edits pending |
| Sales-unit sheets | Back/barrier prompts before possible unsaved changes; cancel stays, confirm closes; preview direct; no drag that bypasses guard | Visual and operational verification pending |

## Role and data checks
- Administrator, allowed branch user, denied branch user, and user without costs.view. Never infer restricted data from empty vs error. Verify quantity activity never returns cost data. Test missing values, partial failure, currency and units separately, pending/empty/error states, saved vs unsaved panel.
- Open each panel with zero matches, one variant, a color, and a product. Check dirty state before changing selection or closing, keyboard Back/Escape and barrier. Confirm no mutation from history-only.
- Confirm purchase totals and saved lines unchanged by grouping; no zero quantity rows emitted by existing matrix implementation.
- No production flags or migrations. Record CI commit/link and test evidence here or in PR. Local Flutter environment cannot resolve tool dependencies offline; manual checks not performed by agent.
