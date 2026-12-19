# P11 — Images block implementation contract

Status: PARTIAL pending final exact-head CI and live PostgREST/JWT plus Storage API verification.

## Ownership and save boundary

- P11 owns `details/images/**` and `ProductSectionKey.productImages` / `ProductSectionKey.colorImages`.
- Image metadata is submitted only through the page-wide B-57 `save_product_definition_full` RPC using the normal `ProductSection` payload. The images block does not call an image-specific save RPC or write metadata tables.
- The shared `product_details_contracts.dart` scope was extended only with lifecycle/disposer registration (`registerDisposer`, `registerSubscription`, and idempotent `dispose`) so page-owned image listeners and subscriptions are detached on teardown. The coordinator, migrations, and prohibited detail sections were not changed.
- P11 publishes `ImagesPreviewSlice` and its existing `StepStatusSlice(7, ...)` from the shared image-preview synchronizer. This is emitted by the page preloader as well as after every image-section change, so preview and step 7 do not depend on opening the Images block.

## Page-level preload and section reuse

- The page preloader is registered for both `ProductSectionKey.productImages` and `ProductSectionKey.colorImages`. The preloader registry invokes a shared function only once per runtime even when that function is registered for multiple keys.
- Both image sections are constructed through `ProductDetailsScope.ensure`. `ImagesBlock` calls the same `ensure` keys and therefore receives the preloaded instances rather than creating replacements.
- Product image metadata is loaded before the Images block is opened. Color image metadata is loaded when the latest `ColorsPreviewSlice` becomes available and reloaded only when the normalized set of persisted color IDs changes.
- The conversion from `ColorsPreviewSlice` rows to persisted color IDs is centralized in `productColorIdsFromPreview`; temporary color keys are excluded.
- Product and color image sections deduplicate concurrent requests. Reopening the Images block or repeating the same color ID set does not issue another request. A failed request remains retryable through the block's existing `section.load` / `loadForColors` actions.
- The shared `publishProductImagesPreview` function is the sole publisher for image preview and step 7. It preserves the previous completion calculation and missing-count behavior; the preloader publishes the initial loading state and every later section notification.
- Preloader subscriptions and section listeners are registered with `ProductDetailsScope` and are detached by `scope.dispose()`, including conflict reload and page teardown. No BuildContext is retained or used after an await.
- Loading/not-yet-loaded image sections do not contribute validation issues before their initial result is available.

## Confirmed storage contract

- Bucket: `product-images`.
- Maximum size: 5 MB.
- Allowed MIME types: `image/jpeg`, `image/png`, `image/webp`.
- Product paths: `products/<product_id>/<uuid>.<ext>`.
- Color paths: `colors/<product_color_id>/<uuid>.<ext>`.
- `product_images`: `id`, `product_id`, `image_url`, `image_type`, `alt_text`, `is_primary`, `sort_order`.
- `color_images`: `id`, `product_color_id`, `image_url`, `image_type`, `alt_text`, `is_primary`, `sort_order`.
- Backend image types: `front`, `back`, `detail`, `fabric`, `other`.
- The partial unique indexes permit at most one primary image per product / product color. P11 validates exactly one primary for every non-empty image group.

## B-57 error and pending-upload lifecycle

The coordinator's current error contract does not invoke `onSaved()` or cleanup when B-57 fails. The registry therefore retains each section's dirty state. P11 follows that contract without adding a failure hook:

1. Upload bytes through the shared `IApiClient` to `product-images` when the user selects a file.
2. Keep the resulting storage path in the owning section's `pendingUploads` list and in the image entry.
3. Build the image metadata in the section's B-57 payload. A failed RPC leaves the same entries, paths, and `pendingUploads` untouched for retry.
4. On B-57 success, the existing coordinator passes `storage_cleanup_paths` to its injected `ProductStorageCleanupImpl` callback. P11 does not create another success-cleanup path for replaced persisted images.
5. For pending, not-yet-saved uploads, remove only on image removal, replacement, `discard()`, or confirmed abandonment. Before every deletion P11 re-reads `product_images` and `color_images` for the owning product. If either table references the path, P11 skips deletion. If either read fails, P11 skips deletion and retains the path for retry.
6. All actual deletes go through the same injected `ProductStorageCleanup` abstraction backed by `ProductStorageCleanupImpl`.

The confirmed abandonment chain is `ProductDetailsUnsavedChangesHandler.discardForGuard()` → page-provided `coordinator.discard()` → registry `discard()` → each loaded section's `discard()`. P11's `discard()` resets the section to its baseline and cleans only its pending, unreferenced uploads.

## Color association

- P11 reads the latest `ColorsPreviewSlice` from the page-scoped `ProductPreviewSnapshotStore`.
- Only colors with a key beginning `id:` can receive images.
- A color with a `temp:` key has upload disabled and displays the translated message «احفظ المنتج أولاً» / “Save the product first”.
- P11 does not send `product_color_temp_id` and does not infer a color ID.

## P11-owned preview contract

P11 publishes the already-declared `ImagesPreviewSlice` through the page-scoped preview hub. Each `values` map represents one image and uses these keys:

| Key | Type | Meaning |
|---|---|---|
| `kind` | `product` or `color` | Image owner |
| `id` | `int?` | Persisted image row ID |
| `temp_id` | `String?` | P11-local image row identity before B-57 |
| `product_color_id` | `int?` | Persisted color owner; null for product images |
| `image_url` | `String` | Storage path in the public bucket; never a signed URL |
| `image_type` | `String` | Backend enum value |
| `alt_text` | `String?` | Accessible description |
| `is_primary` | `bool` | Primary image flag |
| `sort_order` | `int` | Stable display order |

This preview reuses the existing shared slice definitions. The page-level preloader publishes the existing step-7 status through the shared image-preview synchronizer.

## B-57 image contract confirmation (test project SQL)

The applied `public.save_product_definition_full(bigint,timestamptz,jsonb)` definition was inspected directly on test project `mgtkjmkaydqrugvhplci`:

- New `product_images` and `color_images` entries accept `temp_id`; the function returns `product_image_id_map` and `color_image_id_map` keyed by that exact string.
- The Flutter request payload, response model, and section `onSaved()` path use those exact field names. Unit coverage now verifies both product-image and color-image ID reconciliation.
- The RPC is `SECURITY INVOKER`, executable by `authenticated`, and not executable by `anon` on the inspected test project.
- B-57 accepts `product_color_temp_id` for color-image ownership and resolves it through `color_id_map`. However, it validates the uploaded object path against the resolved persisted color ID. Since the client must upload bytes before calling the atomic RPC and cannot know a newly created color ID in advance, P11 correctly keeps uploads to unsaved colors disabled; it must not invent a temporary Storage folder ID.

This confirms the SQL field contract only. It does **not** replace live PostgREST/JWT verification, Storage upload/cleanup API tests, or explicit backend-owner sign-off.

## Residual orphan risk and backend request

Force-closing the app, process termination, or losing connectivity before the user retries/discards can leave newly uploaded objects unreferenced. P11 does not add a parallel client janitor.

**Backend request:** add a scheduled, server-owned cleanup job for bucket `product-images`. It should enumerate objects under `products/` and `colors/`, compare them against `product_images.image_url` and `color_images.image_url`, apply a conservative age/grace window, never delete referenced paths, and report counts/failures. This request is open; P11 does not implement the job.

## Verification

The image-preload regression suite is in `test/features/catalog/products/details/images/product_images_preloader_test.dart`. It covers one-time preload/reuse, step-7 publication before opening the Images block, color-ID change deduplication, retry after a failed preload, and scope disposal during an active request. The existing `product_images_section_test.dart` remains unchanged.

The repository connector does not provide a local Flutter/Dart execution environment. The first CI attempt exposed UI architecture-gate violations and a responsive widget test blocked by `pumpAndSettle` waiting on a perpetual loading animation. P11 was corrected by extracting image tile widgets into a separate presentation file, replacing direct visual dimensions and grid gaps with responsive design tokens, removing a false-positive `Colors.` identifier match, restricting cleanup to tracked pending uploads, and using a bounded frame pump in the responsive matrix. A subsequent inspection found and fixed a missing `buildTestApp` closing delimiter in that matrix test. These are source-level corrections only; they are not a substitute for CI execution.

The current branch is synchronized with its `vscode` base (0 commits behind; 32 commits ahead at the latest comparison). CI run `50217429974` passed Analyze and all five test shards on commit `58494325`, before the later color-image ID-map regression test and contract-documentation updates. The exact latest head must still pass its own CI run before this branch is considered verified. Do not merge until exact-head Analyze and all five test shards pass, and live PostgREST/JWT plus Storage API checks are completed. The architecture boundary tests that must pass include `catalog_details_boundaries_test`, `no_raw_ui_in_features_test`, and `platform_isolation_test`.

## Batch image workspace — UI refinement

The image intake UI is a single batch workspace built on the existing P11 sections and shared Core/platform capabilities:

- The drop target accepts multiple files through the existing `FileDropTarget` adapter.
- The file picker opts into the optional `MultiImagePickerPort`; existing single-image consumers continue to use `ImagePickerPort`.
- Files remain in a local assignment queue until the user confirms each card. This avoids uploading an image to the wrong owner before its destination color is known.
- Each queued image can be assigned to the whole product or one persisted product color, and can be assigned one of the existing backend image types (`front`, `back`, `detail`, `fabric`, `other`).
- On confirmation, the existing `ProductImagesSection` uploads product images under `products/<product_id>/`; the existing `ProductColorImagesSection` uploads color images under `colors/<product_color_id>/`. Both continue to create the existing metadata payload consumed by B-57.
- Existing image cards retain their edit, replace, remove, primary-image and order controls. Per-color groups show whether each saved color has images, and the coverage summary counts saved colors with at least one image.
- Temporary colors remain unavailable as upload destinations until the product/color data is saved, matching the existing B-57 ownership contract. The UI must not invent a temporary color ID or attach a color image to a product image row.
- The local queue is not a saved change until an image is confirmed. Leaving the screen before confirmation discards only the local selection; uploaded and attached-to-section images continue to use the existing unsaved-changes and cleanup lifecycle.

No database schema, image RPC, save coordinator, preview slice, or storage-cleanup implementation is added by this UI refinement.

## Backend acceptance remains open

The batch UI does not close B-39. Backend must still provide the documented REST/JWT evidence for path ownership, file existence and type, permission rejection, attach/delete behavior, and orphan handling. B-57 image ID-map field names and SQL mapping are confirmed against the applied test-project function definition; the live PostgREST/JWT and Storage API behavior remain unverified. Do not mark the image feature API-verified based on Flutter-side tests or SQL inspection alone.


## Image display performance review

- `AppImage.network` delegates to Flutter `Image.network`, which uses Flutter's in-memory global image cache; it does not add a persistent disk cache manager.
- The current product image resolver returns the public Storage object URL. Image tiles constrain display dimensions but still request the original object bytes.
- Explicit `precacheImage` at page initialization is intentionally not added: metadata preload must not force image-byte downloads before a preview or image tile actually displays the image.
- Supabase Storage `render/image` transformations are recommended for bounded thumbnail delivery after confirming project/plan availability, CORS, cache headers, and URL behavior. No transformation URL or persisted path format was changed in P11.
