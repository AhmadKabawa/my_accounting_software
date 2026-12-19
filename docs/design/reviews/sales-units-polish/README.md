# Sales units review

These captures use fixture products and the app’s shared sales-units table and task panel. The mobile viewport is 390 × 900 and the desktop viewport is 1366 × 900.

| Screen | Mobile | Desktop |
| --- | --- | --- |
| Variants | [Capture](mobile-variants.png) | [Capture](desktop-variants.png) |
| Price | [Capture](mobile-price.png) | [Capture](desktop-price.png) |
| Barcode | [Capture](mobile-barcode.png) | [Capture](desktop-barcode.png) |
| Quantity | [Capture](mobile-quantity.png) | [Capture](desktop-quantity.png) |
| Pricing task panel | [Capture](mobile-panel.png) | [Capture](desktop-panel.png) |

The batch test exercises 120 matching rows. The table renders 50 initially, then 100 and 120 after successive requests. Search and filter changes reset the table to 50. The selection test tracks cell builder calls and verifies that changing one selected row leaves the other two rows untouched.

The quantity tab uses the existing available-quantity field. The captures use simulated inventory, prices and barcodes. Hardware scanning, printer delivery and live Supabase writes were outside the local verification.
