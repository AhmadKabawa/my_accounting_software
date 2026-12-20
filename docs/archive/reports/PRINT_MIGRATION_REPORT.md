# PRINT-MIGRATION report

## Scope and integration

- Work branch: `feat/print-migration`.
- Original base: `integration/pricing-ui-cat02-sales-units` at `7ae1e8279ba0e55d2d918df0354fb5f520d71bd9`.
- Integrated the shared print foundation from `a643b2dddb0dcb9a1cd4a61fbfcc730aeee077ab` directly into this branch.
- The later documentation-only core commit `ec0366a451991f450536ecd7fed0d230a1a969f7` passed CI and was merged into this branch without changing the feature implementation.
- The migration branch is intended to be reviewed as a stacked change on `feat/print-core-foundation`; it is one core documentation commit behind that branch and must be reconciled before merge.

## Migration delivered

1. Added characterization coverage for the existing barcode and price-card output before replacing feature-owned renderers.
2. Added feature adapters that map barcode labels and pricing cards to the shared immutable `LabelSpec` / `LabelElement` contract.
3. Routed both features through the shared `PrintLabelsUseCase`, encoders, transports, and profile resolver.
4. Added output media selection:
   - Barcode labels: A4 sheet, 50 × 30 mm label, and continuous roll.
   - Pricing cards: A4 grid, die-cut label, and continuous roll, with 50 × 30 mm and 70 × 50 mm sizes.
5. Replaced legacy document tests with contract-mapping and dispatch tests, and removed the feature-owned HTML document renderers.
6. Removed the legacy `PrintService` / `PrintableDocument` API, old browser adapter factory, paper/format/job contracts, and old label-sheet HTML renderer after migrating the two known feature consumers. Shared payload/result contracts remain because the new encoders and transports use them.

## Verification

- Core foundation commit `a643b2dddb0dcb9a1cd4a61fbfcc730aeee077ab`: CI run `49697540117` succeeded, including Analyze, all five Full tests shards, and CI gate.
- Core documentation finalization commit `ec0366a451991f450536ecd7fed0d230a1a969f7`: CI run `49698715456` succeeded.
- Migration head `77241ac02a0eac8a72a3f03f1831bdeaa3a48fce`: GitHub Actions run `49701897892` completed successfully after this report was committed; Analyze, all five full-test shards (0–4), and CI gate passed. Targeted test was skipped by workflow configuration.
- No local Flutter analyze/test command was run; validation is from GitHub Actions only.
- No separate `flutter build web` job is claimed.

## Hardware and platform limitations

- No physical SENOR GTP-290B3 output test is claimed.
- Serial availability is runtime/platform-dependent. Roll output resolves to the configured serial profile when available and otherwise to browser printing.
- Gap-media ESC/POS alignment, black-mark sensing, TSPL, and physical Arabic shaping remain outside the verified scope. A4 and gap-label layouts use the browser HTML encoder.
- Physical paper feed, margins, cutting, printer drivers, and Arabic shaping still require acceptance testing on the target printer.
