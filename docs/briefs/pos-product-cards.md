# Screen Design Brief · /pos/sale

Composite document in the registered PosLayout. Retain the shift header,
basket tabs, fixed settlement and compact search sheet. No separate index,
CRUD mutations, allocations, attachments or new posting/printing actions.
Keep the existing scan path, customer, invoice currency, draft and receipt.
Use AppCard, AppButton, AppIconButton, AppMoneyDisplayBatch and Money.
Only editable sales.create baskets mutate. Keep sales.discount and
inventory.view_other_branches checks and server validation.

## Findings and interaction

- Aggregate availability can hide missing sizes. Label total stock and
  option count separately. Use the existing available-only filter. Show the
  range in invoice currency and distinguish missing price from zero stock.
- AppProductCard takes title, price, status, action and optional accessory.
  Image mode accepts a cover, compact mode omits it, list uses a horizontal
  layout when space allows. Other screens can supply gallery or colour
  thumbnails through the optional media and options slots. POS receives one
  product image, no reliable colour image or swatch. Never infer a hue.
- Fetch pos_product_variants only on demand. A single priced available SKU
  adds directly. For multiple choices, filter by named colour then tap
  an exact size with price and availability. Preserve duplicate combinations
  using barcode/ID. Preselect the current colour on replacement.
- Allow authorized branch lookup by exact variant even at zero stock.
  A lookup is informational and never changes the selling warehouse.
  Resolve sale lines via paged pos_catalog_lookup, reject stale context.
- Basket line keeps total visible. Direct step controls, manual quantity,
  variant change and removal reuse existing checks and undo. Keep secondary
  discount and branch actions. No financial or inventory policy changes.
- Retain catalog loading, retry and empty reset. Show progress during lookup,
  allow dismissal without mutation. Preserve basket on lookup failure.
- Review RTL/LTR, narrow and desktop widths, enlarged text, dark theme,
  missing media, sold out and unpriced rows, restricted branches, rapid taps,
  duplicate size labels, merge limits and cancellation.
