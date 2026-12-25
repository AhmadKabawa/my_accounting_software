select version,name from supabase_migrations.schema_migrations
where name ilike '%fx%' or array_to_string(statements,' ') ~* '(function (public.post_money_transfer|erp.get_setting)|policy p_read on public.settings)'
order by version;
select p.oid::regprocedure::text as signature,md5(pg_get_functiondef(p.oid)) as fingerprint
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname in ('public','erp') and
(p.proname in ('get_setting','resolve_purchase_rate','is_policy_setting_key','fx_max_deviation_percent')
or p.proname ~ '^(post|reverse)_(money_transfer|payment|sale|purchase|expense)')
order by 1;
