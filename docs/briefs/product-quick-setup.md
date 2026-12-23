# Resumable quick product setup

The Products add menu uses the existing draft wizard for identity and catalog
fields. The quick path then opens the product quick-setup route. The
saved draft is the checkpoint. Colors, sizes and variants continue to use
the product detail editor and its current matrix and save contract.

The final step uses the Core form page, entity picker, field row and guarded
action bar. It shows the product, affected saved variant count, an allowed
branch price list, one price in its currency and one cost in the base
currency. The fields stack on small phones and share a row as space permits.
The route requires a selected operable branch plus catalog, pricing and cost
management permissions. It offers no product publication or bulk selection.

Loading, missing variants, unavailable setup, validation, saving and
recoverable failure are distinct states. Once the draft and variants have
been saved, the user can resume from the draft header. The form retains its
values while checking the result of an uncertain save. A server receipt
identifies completion when the page is reopened.

[Migration 46](../backend/pending_migrations/46_resumable_product_quick_setup.sql)
checks the exact saved variant set and commits both finance operations and
the receipt together. It rejects existing costs, prices or stock in this
initialization path. The current cost and price operators remain the source
of truth for accounting and pricing effects. The migration is pending on
the named test database and must precede operational verification.
