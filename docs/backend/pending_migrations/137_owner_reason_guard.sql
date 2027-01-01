-- Pending migration. Run as one transaction after reviewing the target ledger.
set local search_path = pg_catalog, public;
set local lock_timeout = '4s';
do $patch$
declare
  target regprocedure := 'public.post_payment(bigint)'::regprocedure;
  original text := pg_get_functiondef(target);
  anchor text := $anchor$    perform erp.require_perm(array['owner.transactions']);$anchor$;
  addition text := $addition$
    if pay.status='DRAFT' then
      perform 1 from public.payment_reasons r
        where r.id=pay.reason_id and r.is_active and r.gl_account_id is not null
          and r.applies_to='PAYMENT' and r.payment_type=pay.payment_type
        for share;
      if not found then
        perform erp.raise_err('ERP17','REASON_MISMATCH','Owner payment reason unavailable','OWNER_REASON_UNAVAILABLE');
      end if;
    end if;$addition$;
begin
  if current_user<>'postgres'
     or not exists (select 1 from supabase_migrations.schema_migrations
       where version='20261230191015' and name='131_pos_favorites_before_pagination')
     or exists (select 1 from supabase_migrations.schema_migrations
       where version>'20261230191015' and name not in ('132_portal_settings', '133_portal_catalog', '134_portal_carts', '135_portal_hardening', '136_b70_purchase_invoice_once'))
     or md5(original)<>'8763710a7199003013f4587c4b227216'
     or md5(pg_get_functiondef('erp.post_payment_core(bigint)'::regprocedure))<>'54c71796398bbd540843c4a18cf0697c'
     or md5(pg_get_functiondef('erp.reason_guard()'::regprocedure))<>'5cf2d0214f89f42b61fe7f2299a60d87'
     or not exists (select 1 from pg_proc where oid=target and proowner='postgres'::regrole and prosecdef
       and proconfig=array['search_path=""']
       and proacl::text='{postgres=X/postgres,authenticated=X/postgres,service_role=X/postgres}')
     or has_function_privilege('authenticated','erp.post_payment_core(bigint)','EXECUTE')
     or array_length(string_to_array(original,anchor),1) is distinct from 2 then
    raise exception 'Owner posting baseline changed';
  end if;
  execute replace(original,anchor,anchor||addition);
  if pg_get_functiondef(target) is distinct from replace(original,anchor,anchor||addition)
     or has_function_privilege('anon',target,'EXECUTE')
     or not has_function_privilege('authenticated',target,'EXECUTE') then
    raise exception 'Owner posting patch drift';
  end if;
end $patch$;
