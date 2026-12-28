# Purchase return document

`/purchasing/returns/new` and `/purchasing/returns/:id` · composite editor and read-only detail.
The source is a POSTED purchase invoice and its lines, posted return quantities and warehouse stock.
Draft persistence uses save_purchase_return_draft, posting uses post_purchase_return, and finance opens the
existing supplier refund voucher. Warehouse and variant links seed the editor. Permissions are scoped to
the invoice branch and warehouse and require purchasing.return and costs.view for mutations.

| Capability | Decision | Contract |
|---|---|---|
| Invoice and warehouse selection | Yes | Scoped posted invoice picker, optionally restricted by variant |
| Lines and financial preview | Yes | Group by product; decimal quantity, source unit cost and prorated tax |
| Save, confirm and post | Yes | Fixed single primary action, dirty guard and action-level blockers |
| Cash refund | Yes | Recover a matching voucher from allocations; locked after the voucher posts |
| Posted view and links | Yes | DetailPageTemplate; invoice, voucher and variant history links |
| Reverse, duplicate, print and tab sets | No | No supported reversal or requested output |

Desktop: breadcrumb → [invoice reference | editor fields and lines] → fixed preview and action.
Phone/tablet: breadcrumb → expandable invoice reference → editor sections → fixed preview and action.
One document scroll. The composite-editor exception applies because dependent lines, totals, and a separate
voucher step need a full-page route. Use Core page frame, fields, cards, money, confirmation and dirty guard.
Handle initial load, permission, missing record, validation, disabled RPC, and recoverable failure separately.
Verify the damaged launch, refund recovery, and layouts in both directions and themes.
