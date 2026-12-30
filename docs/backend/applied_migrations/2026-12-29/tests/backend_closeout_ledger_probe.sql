-- Read-only. Run only on the approved test project.
-- Expected: all three columns are true.
with expected(version, name) as (
  values
  ('20261229041245', '95_b37_internal_helper_acl'),
  ('20261229041531', '96_b37_fx_views_invoker'),
  ('20261229042015', '97_b37_cost_read_scope'),
  ('20261229044732', '98_b37_posting_cost_redaction'),
  ('20261229044910', '99_b37_inventory_draft_scope'),
  ('20261229045124', '100_b37_expense_payment_scope'),
  ('20261229045446', '101_b37_finance_reconciliation_scope'),
  ('20261229160543', '102_b37_pos_shift_balance_scope'),
  ('20261229161423', '103_b37_period_session_helper_acl'),
  ('20261229161716', '104_b37_price_detail_scope'),
  ('20261229162128', '105_b37_price_resolver_scope'),
  ('20261229164703', '112_category_max_depth'),
  ('20261229165524', '113_color_identity_hue'),
  ('20261229191046', '115_adm_access_atomic_save')
)
select
  not exists (
    select 1 from expected e
    left join supabase_migrations.schema_migrations m using (version, name)
    where m.version is null or cardinality(m.statements) is distinct from 1
  ) as ledger_matches,
  (
    select count(*) = 3 from pg_trigger
    where not tgisinternal and (
      (tgrelid = 'public.categories'::regclass
       and tgname in ('category_depth_serialize', 'category_depth_validate'))
      or (tgrelid = 'public.colors'::regclass and tgname = 'trg_color_identity')
    )
  ) as catalog_triggers_present,
  to_regclass('public.colors_with_hue') is not null as color_view_present;
