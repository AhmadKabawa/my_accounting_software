-- Test project only, after 132 and 134. Needs one OPEN POS shift with a priced, stocked variant.
-- Everything, including the disabled shift guards, is rolled back.
begin;
alter table public.pos_sessions disable trigger trg_guard;
alter table public.pos_sessions disable trigger trg_pos_shift_v57;
do $test$
declare uid uuid; s bigint; b bigint; tid bigint; v bigint; l bigint; lc bigint; j jsonb; k jsonb; sale jsonb;
 u uuid:=gen_random_uuid(); u2 uuid:=gen_random_uuid(); s1 uuid:=gen_random_uuid(); s2 uuid:=gen_random_uuid(); s3 uuid:=gen_random_uuid();
 items jsonb; got text;
begin
 select x.id,x.cashier_user_id,t.branch_id,t.id into s,uid,b,tid from public.pos_sessions x
  join public.pos_terminals t on t.id=x.pos_terminal_id where x.status='OPEN' limit 1;
 perform set_config('request.jwt.claims',json_build_object('sub',uid,'role','authenticated')::text,true);
 perform set_config('request.jwt.claim.sub',uid::text,true);
 select p.id,p.currency_id into l,lc from public.price_lists p
  where p.id in (select erp.allowed_price_list_ids(b,tid)) order by p.is_default desc,p.id limit 1;
 select pv.id into v from public.product_variants pv join public.products p on p.id=pv.product_id
  where pv.is_active and p.status='published' and erp.portal_available(pv.id,b)>3
  and exists(select 1 from erp.resolve_price_result(pv.id,l,lc,now()) r where r.amount is not null) limit 1;
 assert v is not null, 'no fixture';
 items:=jsonb_build_array(jsonb_build_object('variant_id',v,'quantity','1'));

 j:=public.portal_save_cart(b,u,'{}',items); assert j->>'status'='OPEN';
 got:=null; begin perform public.portal_save_cart(b,u,'{}',items);
 exception when others then get stacked diagnostics got=pg_exception_detail; end;
 assert got='reason=CART_CHANGED', got;
 k:=public.portal_send_cart(u); assert k->'cart'->>'status'='SENT';
 assert public.portal_send_cart(u)->'cart'->>'order_no'=k->'cart'->>'order_no';
 j:=public.portal_cart_inbox(b,s,'{}'); assert j::text !~* 'cost|margin|reserved|on_hand';
 perform public.portal_claim_cart(s,u,s1,l); perform public.portal_claim_cart(s,u,s1,l);
 got:=null; begin perform public.portal_claim_cart(s,u,s2,l);
 exception when others then get stacked diagnostics got=pg_exception_detail; end;
 assert got='reason=CART_ALREADY_CLAIMED', got;
 got:=null; begin perform public.portal_cancel_cart(u);
 exception when others then get stacked diagnostics got=pg_exception_detail; end;
 assert got='reason=CART_CLAIMED', got;
 assert public.portal_release_cart(s,u)->>'status'='SENT';
 perform public.portal_claim_cart(s,u,s1,l);
 j:=public.portal_return_cart(s,u,'why'); assert j->>'status'='RETURNED';
 j:=public.portal_save_cart(b,u,'{}',items,(j->>'updated_at')::timestamptz); assert j->>'status'='OPEN';
 assert public.portal_send_cart(u)->'cart'->>'order_no'=k->'cart'->>'order_no';
 j:=public.portal_my_carts(b,jsonb_build_object('uuid',u,'include_items',true));
 assert jsonb_array_length(j->'items'->0->'items')=1;

 perform public.portal_claim_cart(s,u,s2,l);
 perform public.pos_save_draft(s,s2,jsonb_build_object('price_list_id',l,'currency_id',lc),items);
 perform public.pos_discard_draft(s,s2);
 assert (select status from public.sales_carts where uuid=u)='SENT';
 perform public.portal_claim_cart(s,u,s3,l);
 sale:=public.pos_save_draft(s,s3,jsonb_build_object('price_list_id',l,'currency_id',lc),items);
 perform set_config('erp.pos_checkout_v57',s3::text,true);
 perform public.post_sale((sale->>'id')::bigint);
 perform set_config('erp.pos_checkout_v57','',true);
 assert (select status='CONVERTED' from public.sales_carts where uuid=u);

 perform public.portal_save_cart(b,u2,'{}',items); perform public.portal_send_cart(u2);
 update public.sales_carts set expires_at=now()-interval '1 minute' where uuid=u2;
 perform public.portal_my_carts(b,'{}');
 assert (select status from public.sales_carts where uuid=u2)='EXPIRED';
 got:=null; begin perform public.portal_customer_search(b,'a');
 exception when others then get stacked diagnostics got=pg_exception_detail; end;
 assert got='reason=QUERY_TOO_SHORT', got;

 u2:=gen_random_uuid(); perform public.portal_save_cart(b,u2,'{}',items); perform public.portal_send_cart(u2);
 perform public.portal_claim_cart(s,u2,gen_random_uuid(),l);
 update public.pos_sessions set status='CLOSED',closed_at=now() where id=s;
 assert (select status from public.sales_carts where uuid=u2)='SENT';
 got:=null; begin perform public.portal_cart_inbox(b,s,'{}');
 exception when others then get stacked diagnostics got=pg_exception_detail; end;
 assert got='reason=NO_OPEN_SESSION', got;

 perform set_config('request.jwt.claims',json_build_object('sub',gen_random_uuid())::text,true);
 perform set_config('request.jwt.claim.sub',gen_random_uuid()::text,true);
 got:=null; begin perform public.portal_my_carts(b,'{}'); exception when others then got:=sqlstate; end;
 assert got='ERP16', got;
 assert not has_table_privilege('authenticated','public.sales_carts','select');
 assert not has_function_privilege('anon','public.portal_my_carts(bigint,jsonb)','execute');
end $test$;
rollback;
