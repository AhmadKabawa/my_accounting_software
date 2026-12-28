# INV-02 — transfer index

Route: /inventory/transfers. CRUD list; document mutations are not generic CRUD.
- Read: inventory.view | inventory.transfer | inventory.transfer.approve | reports.view.
- Scope: either warehouse visible, central only with warehouse.central.access. Add: inventory.transfer and an operable source.
- Server: stock_transfers; embedded stock_transfer_items(count); never infer counts from a page.
- Identity: transfer_number, warehouses, status, line count, requested_at. No created_at exists in the documented schema; requested_at is labelled request date, not creation date.
- Core: CrudListScreen/CrudListConfig/CrudDataSection, ListQueryStats, CoreEntityPickerField, AppDateRangeField.
- Yes: four status cards, number search, date/number sorting, status/from/to/direction/date filters, table and cards, detail link, refresh/retry, pagination.
- No: grid (not visual records), bulk, duplicate, inline edit/delete (document lifecycle), export (no contract).
- Desktop: header | cards | toolbar | table; phone: header | wrapped cards | filters | record cards. Engine owns scroll and states.
- Loading, empty, no matches, error/retry and no access use engine/template; unknown counts show a dash.
- Verify 360/600/900/1200, RTL/LTR, dark/light, filter deep links and permissions via CI; real device not available.
