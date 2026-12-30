begin;
set local search_path=pg_catalog,public;
set local lock_timeout='4s';
do $baseline$
begin
  if to_regclass('erp.customer_code_suggestion_seq') is not null
     or to_regclass('erp.supplier_code_suggestion_seq') is not null
     or to_regprocedure('public.suggest_party_role_code(text)') is not null
     or not exists (
       select 1 from pg_index where indexrelid=to_regclass('public.customers_customer_code_key')
         and indisvalid and indisunique
         and pg_get_indexdef(indexrelid)=$idx$CREATE UNIQUE INDEX customers_customer_code_key ON public.customers USING btree (customer_code)$idx$
     ) or not exists (
       select 1 from pg_index where indexrelid=to_regclass('public.suppliers_supplier_code_key')
         and indisvalid and indisunique
         and pg_get_indexdef(indexrelid)=$idx$CREATE UNIQUE INDEX suppliers_supplier_code_key ON public.suppliers USING btree (supplier_code)$idx$
     ) then
    raise exception '128 party code suggestion baseline changed';
  end if;
end $baseline$;
create sequence erp.customer_code_suggestion_seq as bigint no cycle;
create sequence erp.supplier_code_suggestion_seq as bigint no cycle;

create function public.suggest_party_role_code(p_kind text)
returns text language plpgsql volatile security definer set search_path='' as $suggest$
declare
  v_kind text:=upper(btrim(p_kind));
  v_code text;
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Authenticated party actor required');
  end if;
  perform erp.require_perm(array['parties.manage']);
  if v_kind='CUSTOMER' then
    loop
      v_code:='CUS-'||nextval('erp.customer_code_suggestion_seq'::regclass);
      exit when not exists(select 1 from public.customers c where c.customer_code=v_code);
    end loop;
  elsif v_kind='SUPPLIER' then
    loop
      v_code:='SUP-'||nextval('erp.supplier_code_suggestion_seq'::regclass);
      exit when not exists(select 1 from public.suppliers s where s.supplier_code=v_code);
    end loop;
  else
    perform erp.raise_err('ERP22','INVALID_STATE','Unsupported party role for code suggestion');
  end if;
  return v_code;
end $suggest$;
revoke execute on function public.suggest_party_role_code(text) from public, anon, service_role;
grant execute on function public.suggest_party_role_code(text) to authenticated;
do $acl$
begin
  if exists (
    select 1 from (values ('anon'),('authenticated'),('service_role')) as r(role_name)
    cross join (values ('erp.customer_code_suggestion_seq'),('erp.supplier_code_suggestion_seq')) as s(seq_name)
    where has_sequence_privilege(r.role_name,s.seq_name,'USAGE,SELECT,UPDATE')
  ) or has_function_privilege('anon','public.suggest_party_role_code(text)','EXECUTE')
    or has_function_privilege('service_role','public.suggest_party_role_code(text)','EXECUTE')
    or not has_function_privilege('authenticated','public.suggest_party_role_code(text)','EXECUTE') then
    raise exception '128 party code suggestion ACL is unsafe';
  end if;
end $acl$;
commit;
