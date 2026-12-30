# T-B2 — transfer reversal evidence

Observed on test project `mgtkjmkaydqrugvhplci`. The catalog exposes `reverse_money_transfer(bigint,text)` to `authenticated` and denies execute to `anon`. The routine requires `accounting.post`, verifies operating scope for both branch-bound accounts, locks the transfer and its original posted journal, and requires an open period. A successful call writes a reversal transfer referencing the original, reverses the journal, then marks the original `REVERSED`. The response contains `transfer_id`, `reversal_transfer_id`, and `reversal_journal_id`.

The [existing drawer SQL fixture](applied_migrations/2026-12-28/tests/72_pos_drawer_financial_movements_tests.sql) passed in the test project. The cash-to-bank transfer leaves the bank side unassigned to the drawer; a reversal restores the fixture's expected cash. Repeating the reversal returned `ERP02`, left one reversal row, and did not change the drawer amount. To repeat the additional assertion in the same rollback-only fixture, add the following immediately after the successful reversal and its restored-cash assertion:

```sql
  begin
    perform public.reverse_money_transfer(transfer_id,'Rollback-only replay check');
    raise exception 'Expected rejection of a repeated transfer reversal';
  exception when sqlstate 'ERP02' then null;
  end;
  if (select count(*) from public.money_transfers where reversal_of_id=transfer_id) <> 1
     or erp.pos_expected_for_account(session_id,cash_id) is distinct from 100 then
    raise exception 'Repeated reversal changed the drawer or reversal count';
  end if;
```

Observed sentinel: `Drawer regression and repeated reversal passed; fixtures rolled back`. PostgreSQL role tests use simulated claims. Cross-branch denial, true concurrency, real HTTP/JWT and the separate draft-cancellation transition still require their own runtime evidence. This test does not cover owner payment attribution, and no migration or production operation was performed.
