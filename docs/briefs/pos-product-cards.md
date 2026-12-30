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

## Second pass · UI UX Pro Max 2.15.0

- Problem: product layouts had the same reading order, variant selection
  always interrupted browsing, and a successful add was hard to spot.
- Image grid gives the cover a separate surface and favorite control.
  Compact tiles lead with name and price. Wide lists align identity, price
  and action. Width and scaled text decide when to stack (Flutter 11/13/44).
- Expand named colours and exact size actions in the selected tile on demand.
  Reuse the same choices in the cart dialog. Show local stock and quantity
  in this basket separately. Keep loaded choices scoped to basket and currency.
- UX 10/33/34/37, Flutter 25/28/43 and app-interface 6/7/27/29:
  loading, retry, live quantity, text plus icon, spaced controls, semantic
  theme surfaces and no forced text scaling. Preserve RTL reading order.
- Test narrow Arabic with enlarged labels and English desktop. Verify
  cancelling leaves quantity untouched and changing tabs clears choices.

## Third pass · stable sale grid

Supersedes on-demand expansion above. UX 19 and 112, Flutter 13 and 44:
reserve equal bands per view and scale with text. Keep the union of sizes
in server order across all colours. Fetch choices once per mounted tile.
Selecting colours or sizes only changes local selection, price and stock.
Use AppColorSwatch from the authorized product context, with an initial and
accessible name if the colour is missing. Never derive hues from names.
Only an exact priced selection with local stock enables Add. Resolve ambiguous
labels in the detailed picker. Remote branch indicators need a positive
authorized lookup. Keep details in the basket and give totals their own space.

## Cashier workspace

Use the uniform card's opt-in `quickAction` in both the tile and grid extent.
On a short terminal the first Add button previously fell below the viewport.
Keep the action directly below price and stock. Reserve full touch targets for
choices underneath it. Preserve the existing variant selection and add guards.
