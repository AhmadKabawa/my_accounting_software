-- Internal read-only review of unlinked cash movements on configured POS cashboxes.
-- An account match is evidence for review; historic terminal configuration and
-- physical custody cannot be determined from the current configuration.
begin read only;

with drawer_accounts as (
  select distinct f.id, cb.branch_id
  from public.financial_accounts f
  join public.cashbox_accounts ca on ca.id=f.cashbox_account_id
  join public.cashboxes cb on cb.id=ca.cashbox_id
  join public.pos_terminals t on t.cashbox_id=cb.id and t.branch_id=cb.branch_id
  where f.type='CASH'
)
select f.id as movement_id, a.branch_id, f.financial_account_id, f.currency_id,
       f.transaction_date, f.direction, f.amount, f.transaction_type,
       f.reference_type, f.reference_id
from drawer_accounts a
join public.financial_transactions f on f.financial_account_id=a.id
where f.pos_session_id is null
  and f.transaction_type in ('EXPENSE','PAYMENT','TRANSFER')
order by f.transaction_date, f.id;

rollback;
