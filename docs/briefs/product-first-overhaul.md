# CAT-10 product-first overhaul — Screen Design Brief

Baseline: `fb6e544ae8`. PR #283 is merged. The current tree has
`ProductLine`, `ProductLineExpander`, the document adapter and the product
task launcher. The purchase create/edit routes are mounted today, superseding
the route observation in the earlier purchase brief.

## UX review before implementation

| Priority | Observed in source | Impact and decision |
| --- | --- | --- |
| P0 | `PurchaseEntryValueSection` passes an unbounded grouping to `FormFieldRow` (maximum four). | Selecting a fifth variant, color or size group can abort the add-product dialog. Keep the Core contract and bound each row. |
| P1 | `PurchaseEntryDialog` repeats color and variant chips and uses independent levels for quantity, cost and warehouse. Detail has its own draft matrix. | The common action takes several separate steps. Make the product line the entry and use one existing matrix surface for exceptions. |
| P1 | `PurchaseInvoiceFormScreen` puts invoice fields and product entry in the scrolling form. Sales detail and returns render variant lines directly. | Give purchase capture and settlement distinct regions. Use the registered product renderer for document lines, with persisted variant identity in disclosures. |
| P2 | `ProductTypeLinkSection` repeats tab title/count; each tab offers its own add and management controls. | Put compact linked-row search and add on one toolbar. Keep master-data management and quick create discoverable in the picker. |
| P1 | Sales credit requires an invoiced customer; inventory and reorder list contracts are variant-paged. | Keep credit for anonymous invoices blocked until a return-only customer contract is delivered. Require product-scope paging/totals and reorder policy support before claiming those inventory changes. |

Review method: repository `screen-ux-review` and UI UX Pro Max Flutter
guidance. Source evidence only at this stage. Adopt pane constraints, existing
theme tokens, action labels and touch targets. Verify long Arabic/English
labels, keyboard order, text scaling, disclosure semantics and focus return.

## Routes, data and actions

| Scope / type | Existing contract and authorized actions | Composition and states |
| --- | --- | --- |
| Product-type detail, four relationship tabs / entity detail with scoped associations | Product type ID and existing tab relation/option loaders. Scoped option IDs and localized labels. Keep existing manage checks for linking, removal and country-independent position changes; quick create uses the owning catalog editor only where available. | Existing detail hierarchy and tab counts. One compact search and add toolbar. AppEntityPicker handles option search/filter/sort, selection, manage and supported quick create. Use icon tooltips for row actions and consistent move icons. Preserve loading, partial option failure and distinct source-empty/no-results states. |
| Purchase create/edit and detail / composite documents; add product / short operation | Existing purchase form cubit, branch/warehouse access, real supplier and product references, invoice currency/rounding, authorized variant IDs and receiving warehouses. Draft writes keep existing variant plus warehouse lines and submit gates. Cost details follow existing costs access. | Keep the existing document/detail actions, grouped line adapter and purchase matrix. Closed line shows identity, quantity, price and total when available. Disclosure exposes actual variants. Keep invalid/dirty/busy/denied/error/retry and partial cost states. |
| Sales invoice and both returns / composite documents | Existing sales and purchase document/return line IDs, quantities, line amounts and currency. Return eligibility and posting stay with each owning feature. Sales credit for a named invoice preserves its immutable customer. | Use read-only or editable line profiles with existing quantity input and refund/purchase action summaries. Keep denial, unavailable invoice, empty eligible lines, validation, submitting, error and posted results. Anonymous credit depends on the backend request. |
| Inventory balances / read-only, inventory management / existing CRUD and composite operations | Balance source pages by variant and warehouse. Reorder source/pages/writes are keyed by variant and warehouse, with warehouse-scoped access. Existing count, adjustment and reorder routes remain authorized independently. | Retain CrudListScreen for the index and server-owned counts. Consolidate navigation actions. A complete product total requires authorized product paging and aggregation; the product work panel needs the warehouse-scoped defaults/overrides contract before it can persist reorder rules. |

### Capabilities and layout

- Detail: identity and scoped loading, section actions, tabs and related counts
  are required. No additional history/export, alternate view or edit lifecycle.
- Documents: header, lines, supported totals, guarded actions and authorized
  existing print are in scope. No new generic CRUD, print, allocation, export or
  cross-currency calculation. Use stable document/line IDs and existing money
  formatting; unknown or hidden amounts stay unavailable.
- Short operation: product identity, one uniform value per field, a single
  disclosure to variant editing, one body scroll and a guarded apply action.
  No extra posting action. Existing validation retains incomplete input.
- Inventory: preserve the existing list engine and controls for search, ordering,
  paging, count and states. No new summaries from loaded pages. Expose only
  actions supported by scoped data and permissions. No new exceptions requested.
- 360/600: one reading path, compact picker trigger, product then measurements
  and disclosure, purchase actions reachable at the bottom. 900: reflow based
  on the usable pane. 1200: purchase workspace with lines and barcode/search
  beside the supplier/warehouse/currency/total/save region. Use Core spacing,
  directional alignment and an independently scrolling matrix when needed.
- Layout: `phone [header → search/barcode → lines → context | total/save]`;
  `wide [header → search/barcode + lines | context + total/save]`.
  Product detail uses `tabs → search/add → relation rows`. The owning feature
  retains draft state, permissions and typed requests. Catalog owns the shared
  line renderer through the composition-root adapter.
- Acceptance: test the actual purchase entry dialog with five variants and a
  selectable input above the fourth. Exercise the supported flows at
  360/600/900/1200 in RTL and LTR, light and dark, with isolated fixtures. Check
  error/retry, persistence identities, long content, access loss and visual
  evidence as available. Record the exact SHA and CI results.

[Backend contract requests](../backend/cat-10-product-first-ui-contracts.md) cover blocked sales credit, product identities and inventory policy.

### Inventory balance detail for an explicitly selected product

The balance index retains server row counts, scope, sorting and paging. With
one product selected and no variant or text search, the page opens a read-only
ProductLine using one bounded read of that product in the same authorized
warehouse scope. Exact count, a complete result and distinct variant/warehouse
identities are required before totaling. Group with verified variant unit IDs,
use current catalog labels, and show an unavailable state for unknown units
or incomplete reads. The existing rows disclose the warehouse and movement
entry points. Search/variant filters bypass the product detail; loading, retry,
empty and access loss retain their own state. Product paging for the entire
index still needs the backend contract. Test the scope and incomplete result,
incompatible units and the existing responsive list behavior.

## Follow-up — product panels from the purchase cashier draft

The existing purchase composite document preserves its form state, line editor,
variant matrix, monetary validation and save controls. The CAT-10 stage 13 draft
line gains the same product context and accounting cost entry points as invoice
detail. Open the existing Core ProductTaskLauncher overlay in read-only mode for
the positive product ID and the distinct positive variant IDs of this basket
group. Product status requires the existing catalog module access, and cost uses
its separate permission. Omit the actions for an unresolved group or an
unavailable module, and disable them while the draft is busy. Keep catalog
loading/error/empty states inside the authorized work panel. This introduces no
new data request until an operator opens a panel and no new mutation.
Test the cashier route with a restored in-memory draft, permitted and denied
modules, exact variant scope and the same lines after both panel actions.

## Follow-up — open reorder levels for the selected stock product

The inventory stock action can lend the selected product and warehouse to the
existing B9 CRUD route. B9 already exposes `v_reorder_levels.product_id` and
`warehouse_id`; apply both before paging and to every statistic. The scoped
route holds the product when changing warehouse, clearing ordinary filters or
paging. Read and operation grants remain with the existing ReorderScope and RLS.
A product label identifies the scope, along with existing loading, error,
no-results and retry states. Open the unscoped route from navigation as before.

Reuse the Core CRUD engine, warehouse picker, summary cards, search, sorts and
stable variant IDs. Existing supported per-variant edits and purchase proposal
selection are bounded to that product. Cross-warehouse copy is available from
the unscoped route because its preview contract covers every stored variant.
The product default, inherited policy and apply-to-all remain backend requests.
Test both the inventory action path and list/count filters, including filter
clear and warehouse navigation, with an isolated repository.

## Follow-up — visual route evidence

Capture the existing purchase cashier and selected inventory product widget
routes on Linux CI with isolated fixtures and the application fonts. Keep
the full width, direction and theme assertions, and save representative PNGs
for 360 RTL dark, 600 LTR light, 900 RTL light and 1200 LTR light. Include the
scanned purchase entry dialog, populated cashier and inventory variant
disclosure where exercised.
Publish through the existing product-line evidence artifacts. Record the CI
head, capture state and limitations. A widget raster does not validate live
warehouse data, an authenticated deployment or a physical scanner.

## متابعة أسطر المبيعات في المستندات

- صفحات فاتورة البيع والمرتجع المرحّل تفاصيل للقراءة، وصفحة إنشاء المرتجع مستند مركّب. المشكلة هي تكرار عنوان المنتج عند بيع أكثر من متغير أو تكرار بند البيع.
- عقد القراءة يضيف `product_id` و`variant_id` اختياريين لبنود المستند وسياق المرتجع. صلاحيات `sales.view` و`sales.return` ونطاق الفرع من الدوال الحالية.
- نعم لسطر ProductLine قابل للتوسيع، يعرض عدد البنود وصافيها المحفوظ في التفاصيل. الكميات والأسعار محفوظة لكل بند لأن الوحدة قد تختلف بين متغيرات المنتج. البنود بلا هوية مستقرة تبقى منفصلة.
- نعم لحفظ حالة اختيار البند والسبب عند فتح التفاصيل وإغلاقها، ولفتح مجموعة المتغير عند مسحه. المعرّف المستخدم في طلب الترحيل يظل معرّف بند الفاتورة.
- تبقى ترويسة المستند والرجوع والإجراءات وحالات التحميل والمنع والفراغ والخطأ وإعادة المحاولة على المسارات الحالية. يبقى الإيصال من لقطة البيع المحفوظة.
- لا لخصائص تحرير المستند المرحّل أو إعادة حساب مستحقات المرتجع في العارض أو إضافة شاشة مستقلة. حقول المستند وأقسامه ونمطه المتجاوب تستخدم Core الحالي.
