# Product Details loading policy

This policy defines when Product Details sections may create their section state and issue network requests. It is intended to keep the initial page responsive while preserving preview/completion correctness and permission boundaries.

## Load before opening a tab

Preload only lightweight metadata required by the product preview, review state, or completion indicators:

- **Colors** — needed to resolve color-owned metadata and preview.
- **Size groups / sizes** — needed by preview and completion.
- **Product image metadata and color image metadata** — needed to expose the primary product image and image coverage in preview, and to calculate step 7 before the Images block is opened. Image bytes are not downloaded by the section preloader; it loads metadata rows only.

Preloaded sections must be created through the page's `ProductDetailsScope.ensure(...)`. A later block must reuse those exact section instances. A loader must deduplicate concurrent calls and repeated requests for the same key/ID set.

## Load only on demand

The following data can be materially larger or is specific to an interaction, so do not preload it with the page:

- Barcode rows and barcode lookup data.
- The variants matrix and other full variant-board data.

Their existing block/manager should load them when the relevant section or interaction is opened. Summary widgets may continue to load only the subset they explicitly need, after their existing permission checks.

## Permission-gated data

Do not issue requests for sensitive or operational sections merely because the product details page was opened:

- Pricing, costs, margins, and price rules must be gated before obtaining/creating the pricing Cubit. Existing price entry points check the relevant catalog/pricing/cost permissions before calling `ProductPricingCubitProvider.obtain`; the sales-units summary also checks its price visibility permissions first.
- Inventory/quantity data must be gated by `inventory.view` before obtaining the pricing-backed quantity view. The quantity block checks this permission before obtaining the shared pricing Cubit.
- Do not register pricing or quantity sections in `ProductDetailsPreviewPreloaders`. If permission is absent, show the existing permission state without creating the data owner or starting a request.

Permission checks in the client are a presentation/data-minimization boundary, not a replacement for server-side authorization and RLS.

## Image bytes, cache, and transformations

- `AppImage.network` currently delegates to Flutter's `Image.network` / `NetworkImage`. Flutter's global `ImageCache` provides in-memory image caching; this is not an application-managed persistent disk cache. `AppImage` does not add a separate cache-manager layer.
- Do not call `precacheImage` for every product image at page initialization. That would fetch image bytes before the Images block or preview actually needs them, increasing bandwidth and memory pressure. Let visible `Image.network` widgets populate Flutter's normal image cache. Consider explicit precaching only for a single primary image when a measured preview transition demonstrates a visible decode/network delay.
- Product image paths are currently resolved to the public `/storage/v1/object/public/product-images/...` URL. The current display path therefore requests the original stored object; the image tile constrains its rendered dimensions but does not reduce the bytes transferred.
- **Recommendation, not implemented here:** evaluate Supabase Storage image transformations through the `/storage/v1/render/image/public/...` endpoint for thumbnails (bounded width/height, cover/contain as appropriate, and a suitable output quality/format). Confirm plan/feature availability, CORS, cache headers, URL signing/public-bucket behavior, and whether the same transformation can be used consistently by product preview and image tiles before changing the resolver or persisted data. Keep the original object URL for full-size viewing and editing.

## Lifecycle and failure behavior

- Preloaders run from the page runtime's initialization and own no BuildContext.
- They use the same section instances later returned to the block by `scope.ensure`.
- Subscriptions and listeners created by a preloader are registered with `ProductDetailsScope` and are detached by `scope.dispose()`, including conflict reload and page teardown.
- A failed section load remains marked failed and can be retried by the owning block. A preloader must not create an unbounded retry loop or hide an unexpected thrown error.
- A loading or not-yet-loaded image section is not treated as a completed validation result. The preview and step status are published from the shared image-preview synchronizer on initial state and every subsequent section change.

## Verification notes

This policy describes the intended behavior. The exact commands actually run, CI run/head, and any unverified behavior must be recorded in the implementation PR and P11 contract; do not infer successful validation from source inspection alone.
