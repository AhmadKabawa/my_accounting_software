begin;
set local lock_timeout='3s';
insert into public.permissions(code,name,module) values('sales.return_assign_customer','تعيين زبون لمرتجع بيع','sales') on conflict (code) do nothing;
insert into public.role_permissions(role_id,permission_id) select r.id,p.id from public.roles r, public.permissions p
  where r.code='SUPER_ADMIN' and p.code='sales.return_assign_customer'
    and not exists(select 1 from public.role_permissions x where x.role_id=r.id and x.permission_id=p.id);
create function erp.has_party_pick_permission() returns boolean language sql stable security definer set search_path to '' as
$$ select erp.has_permission('parties.view') or erp.has_permission('parties.quick_add') or erp.has_permission('parties.manage') $$;
create function erp.return_customer_assignment(p_sale_customer bigint) returns jsonb language sql stable security definer set search_path to '' as $$
  select jsonb_build_object('version',1,'allowed',reason is null,'denial_reason',reason,
    'can_search',erp.has_permission('parties.view'),
    'can_quick_add',erp.has_permission('parties.quick_add') or erp.has_permission('parties.manage'))
  from (select case when p_sale_customer is not null then 'INVOICE_HAS_CUSTOMER'
    when not erp.has_permission('sales.return_assign_customer') then 'NO_ASSIGN_PERMISSION'
    when not erp.has_party_pick_permission() then 'NO_CUSTOMER_PERMISSION' end as reason) x
$$;
create function erp.resolve_return_customer(p_sale_customer bigint, p_method text, p_request jsonb)
returns bigint language plpgsql security definer set search_path to '' as $$
declare v_id bigint; v_ok boolean;
begin
  perform set_config('erp.return_customer','',true);
  if p_sale_customer is not null then
    if p_request ? 'customer_id' then perform erp.raise_err('ERP18','RETURN_CUSTOMER_FIXED','The invoice customer cannot be changed'); end if;
    return p_sale_customer;
  end if;
  if p_method<>'CUSTOMER_CREDIT' then
    if p_request ? 'customer_id' then perform erp.raise_err('ERP22','RETURN_CUSTOMER_NOT_APPLICABLE','A customer is accepted for credit refunds only'); end if;
    return null;
  end if;
  if not erp.has_permission('sales.return_assign_customer') or not erp.has_party_pick_permission() then
    perform erp.raise_err('ERP16','RETURN_CUSTOMER_PERMISSION_DENIED','Missing permission to assign a customer to the return');
  end if;
  if jsonb_typeof(p_request->'customer_id') is distinct from 'number' or (p_request->>'customer_id') !~ '^[0-9]{1,18}$' then
    perform erp.raise_err('ERP22','RETURN_CUSTOMER_REQUIRED','Choose a customer for the credit');
  end if;
  v_id:=(p_request->>'customer_id')::bigint;
  select c.is_active and p.is_active into v_ok from public.customers c join public.parties p on p.id=c.party_id
    where c.id=v_id for share of c,p;
  if not found then perform erp.raise_err('ERP18','RETURN_CUSTOMER_NOT_FOUND','Customer not found'); end if;
  if not v_ok then perform erp.raise_err('ERP22','RETURN_CUSTOMER_INELIGIBLE','Customer is inactive'); end if;
  perform set_config('erp.return_customer',v_id::text,true);
  return v_id;
end $$;
revoke all on function erp.has_party_pick_permission(), erp.return_customer_assignment(bigint), erp.resolve_return_customer(bigint,text,jsonb) from public, anon, authenticated;
do $migration$
declare p record; d text;
begin
  for p in select * from (values
   ('erp.sales_return_guard()', $a$if new.customer_id is distinct from s.customer_id then$a$,
    $b$if new.customer_id is distinct from s.customer_id and not coalesce(s.customer_id is null and new.refund_method='CUSTOMER_CREDIT'
      and current_setting('erp.return_customer',true)=new.customer_id::text,false) then$b$),
   ('erp.sales_history_rows(boolean,boolean)', $a$coalesce(r.return_date,s.sale_date),s.customer_id,$a$, $b$coalesce(r.return_date,s.sale_date),coalesce(r.customer_id,s.customer_id),$b$),
   ('erp.sales_history_rows(boolean,boolean)', $a$cu.id=s.customer_id$a$, $b$cu.id=coalesce(r.customer_id,s.customer_id)$b$),
   ('public.post_sales_return(bigint)', $a$select c.party_id into v_party from public.customers c where c.id = s.customer_id;$a$,
    $b$if s.customer_id is not null and r.customer_id is distinct from s.customer_id then
    perform erp.raise_err('ERP18','RETURN_CUSTOMER_FIXED','The invoice customer cannot be changed');
  end if;
  select c.party_id into v_party from public.customers c where c.id = r.customer_id;$b$),
   ('erp.post_payment_core(bigint)', $a$c.id=s.customer_id where r.id=al.sales_return_id$a$, $b$c.id=coalesce(r.customer_id,s.customer_id) where r.id=al.sales_return_id$b$),
   ('public.create_and_post_sales_return(jsonb)', $a$'request_id','sale_id','warehouse_id','refund_method','session_id','items']$a$, $b$'request_id','sale_id','warehouse_id','refund_method','session_id','items','customer_id']$b$),
   ('public.create_and_post_sales_return(jsonb)', $a$'INVALID_STATE','Request UUID has already been used$a$, $b$'REQUEST_ID_REUSED','Request UUID has already been used$b$),
   ('public.create_and_post_sales_return(jsonb)', $a$(v_method='CUSTOMER_CREDIT' and (s.customer_id is null or v_session is not null))$a$, $b$(v_method='CUSTOMER_CREDIT' and v_session is not null)$b$),
   ('public.create_and_post_sales_return(jsonb)', $a$values(s.id,s.customer_id,s.branch_id,$a$, $b$values(s.id,erp.resolve_return_customer(s.customer_id,v_method,p_request),s.branch_id,$b$),
   ('public.create_and_post_sales_return(jsonb)', $a$v_subtotal:=erp.sales_return_cumulative_amount(s.id,v_return);$a$,
    $b$v_subtotal:=erp.sales_return_cumulative_amount(s.id,v_return);
  if s.customer_id is null and v_method='CUSTOMER_CREDIT' and v_subtotal>(v_context->>'cash_limit')::numeric then
    perform erp.raise_err('ERP22','RETURN_CREDIT_EXCEEDS_PAID','Credit exceeds the amount paid on this invoice');
  end if;$b$),
   ('public.create_and_post_sales_return(jsonb)', $a$'payment_id',v_payment);$a$,
    $b$'payment_id',v_payment) || (select jsonb_build_object('customer_id',x.customer_id,'customer',pt.name)
      from public.sales_returns x left join public.customers cu on cu.id=x.customer_id left join public.parties pt on pt.id=cu.party_id where x.id=v_return);$b$),
   ('public.get_sale_return_context(bigint)', $a$'cash_limit',greatest(v_paid-v_refunded,0)::text,$a$,
    $b$'cash_limit',greatest(v_paid-v_refunded-case when s.customer_id is null then (select coalesce(sum(x.subtotal),0) from public.sales_returns x
      where x.sale_id=s.id and x.status='POSTED' and x.refund_method='CUSTOMER_CREDIT') else 0 end,0)::text,$b$),
   ('public.get_sale_return_context(bigint)', $a$'items',coalesce(v_items,'[]'::jsonb));$a$,
    $b$'items',coalesce(v_items,'[]'::jsonb),'customer_assignment',erp.return_customer_assignment(s.customer_id));$b$)
  ) x(fn,before_text,after_text)
  loop
    d:=pg_get_functiondef(p.fn::regprocedure);
    if strpos(d,p.after_text)>0 then continue; end if;
    if length(d)-length(replace(d,p.before_text,''))<>length(p.before_text) then raise exception 'Unexpected definition of % near %',p.fn,p.before_text; end if;
    execute replace(d,p.before_text,p.after_text);
  end loop;
end $migration$;
notify pgrst, 'reload schema';
commit;
