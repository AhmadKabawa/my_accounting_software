# P11 — Images block implementation contract

Status: PARTIAL pending final CI and B-57 image-ID-map confirmation.

## Ownership and save boundary

- P11 owns `details/images/**` and `ProductSectionKey.productImages` / `ProductSectionKey.colorImages`.
- Image metadata is submitted only through the page-wide B-57 `save_product_definition_full` RPC using the normal `ProductSection` payload. The images block does not call an image-specific save RPC or write metadata tables.
- No edits are made to `product_details_contracts.dart`, the coordinator, migrations, or the prohibited detail sections.
- P11 does not publish `StepStatusSlice(7, ...)`. The shared step-7 aggregation gap remains with P7.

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

This preview does not alter shared slice definitions or claim ownership of step 7.

## Open B-57 questions for the owner

1. **Unsaved color association:** Does B-57 accept `product_color_temp_id` on a `color_images` entry and resolve it through the same transaction's color ID map? P11 intentionally does not send it and keeps temp-color uploads disabled. Please confirm whether this is the intended safe behavior until the color is persisted.
2. **Image ID-map input:** Confirm that new product/color image entries accept `temp_id`, and that `product_image_id_map` / `color_image_id_map` use that exact value as their key. P11 uses `temp_id` for local image-row correlation; this remains an integration question until B-57's owner confirms the exact request/response field names.

## Residual orphan risk and backend request

Force-closing the app, process termination, or losing connectivity before the user retries/discards can leave newly uploaded objects unreferenced. P11 does not add a parallel client janitor.

**Backend request:** add a scheduled, server-owned cleanup job for bucket `product-images`. It should enumerate objects under `products/` and `colors/`, compare them against `product_images.image_url` and `color_images.image_url`, apply a conservative age/grace window, never delete referenced paths, and report counts/failures. This request is open; P11 does not implement the job.

## Verification

The repository connector does not provide a local Flutter/Dart execution environment. The first CI attempt exposed UI architecture-gate violations and a responsive widget test blocked by `pumpAndSettle` waiting on a perpetual loading animation. P11 was corrected by extracting image tile widgets into a separate presentation file, replacing direct visual dimensions and grid gaps with responsive design tokens, removing a false-positive `Colors.` identifier match, restricting cleanup to tracked pending uploads, and using a bounded frame pump in the responsive matrix. A subsequent inspection found and fixed a missing `buildTestApp` closing delimiter in that matrix test. These are source-level corrections only; they are not a substitute for CI execution.

The current PR branch is four commits behind its `vscode` base. Do not merge this PR until the base is reconciled, the exact-head Analyze job and all five test shards pass, and the B-57 image ID-map fields are confirmed. The repository connector has not yet returned an Actions run for the latest head, so the latest edits remain NOT_VERIFIED. The architecture boundary tests that must pass include `catalog_details_boundaries_test`, `no_raw_ui_in_features_test`, and `platform_isolation_test`.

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

The batch UI does not close B-39. Backend must still provide the documented REST/JWT evidence for path ownership, file existence and type, permission rejection, attach/delete behavior, and orphan handling. B-57 image ID-map field confirmation also remains an integration gate. Do not mark the image feature API-verified based on Flutter-side tests alone.
