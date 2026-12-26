# Payment voucher overlay

Payment lists, party lists and details, balances and purchase details launch the same permission-scoped voucher dialog above their current route. In-page launches retain the originating screen and refresh after close. The direct create and voucher URLs still offer the editor or posted detail for bookmarks and shared links.

The renderer is the existing EntityEditor transaction dialog. It keeps branch, party and invoice context, draft and posting actions, currency and payment lines, loading and retry, and dirty-close handling. Existing voucher and invoice read/write grants apply. Purchase posting injects the receipt editor from finance routing and retains the idempotent retry task. No screen exception applies.
