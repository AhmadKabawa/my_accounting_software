-- PUR-04 owner-run integration test only on mgtkjmkaydqrugvhplci. All writes roll back.
begin;
set local lock_timeout='5s'; set local statement_timeout='90s';
do $actors$
declare uid uuid; tag text; party bigint; emp bigint; role_id bigint; b bigint; mode text;
begin
 perform set_config('request.jwt.claims','{"sub":"e509914b-a309-4da1-8dab-210860c32e35","role":"authenticated"}',true);
 for mode in select unnest(array['manager','limited','no_cost','no_inventory']) loop
   uid:=gen_random_uuid(); tag:='t94_'||left(replace(uid::text,'-',''),10);
   b:=case when mode='limited' then 2 else 1 end;
   if mode in ('manager','limited') then
     select id into strict role_id from public.roles where code='MANAGER' and is_active;
   else
     insert into public.roles(code,name) values(tag,tag) returning id into role_id;
     insert into public.role_permissions(role_id,permission_id)
       select role_id,p.id from public.permissions p
       where p.code in ('purchasing.return','purchasing.view')
         or (mode='no_inventory' and p.code='costs.view');
   end if;
   insert into auth.users(id,email,aud,role) values(uid,tag||'@example.invalid','authenticated','authenticated');
   insert into public.parties(party_type,name) values('PERSON',tag) returning id into party;
   insert into public.employees(party_id,branch_id,employee_code) values(party,b,tag) returning id into emp;
   insert into public.users(id,employee_id,username,email) values(uid,emp,tag,tag||'@example.invalid');
   insert into public.user_roles(user_id,role_id) values(uid,role_id);
   insert into public.user_branch_access(user_id,branch_id,can_view,can_operate) values(uid,b,true,true);
   perform set_config('pur04.'||mode,uid::text,true);
 end loop;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('pur04.manager'),'role','authenticated')::text,true);
end $actors$;
set local role authenticated;
do $test$
declare
 sc record; inv bigint; orig1 bigint; orig2 bigint; rid bigint; pay bigint; line bigint; party bigint;
 q jsonb; res jsonb; hdr jsonb; items jsonb; saved jsonb;
 v_sub numeric; v_tax numeric; v_total numeric; v_rec numeric; v_paid numeric; v_prev numeric;
 idx int; partial_qty1 numeric; partial_qty2 numeric; v_role text;
 v_count int; v_before numeric; v_after numeric;
begin
 assert not erp.is_super_admin() and erp.has_permission('purchasing.post') and erp.has_permission('purchasing.return') and erp.has_permission('finance.payments') and erp.has_permission('costs.view');
 assert not has_function_privilege('anon','public.purchase_return_quote(bigint)','execute');
 assert not has_function_privilege('authenticated','erp.pur04_return_lines(bigint)','execute');
 assert not has_function_privilege('authenticated','erp.pur04_validate_refund_payment(bigint)','execute');
 assert not has_table_privilege('authenticated','erp.purchase_return_refund_drafts','select');
 select coalesce(sum(t.total),0) into v_before from public.purchase_return_totals(1) t where t.currency_id=1;
 select s.party_id into strict party from public.suppliers s where s.id=2;
 for sc in select * from (values
   ('none',0::numeric,0::numeric,0::numeric,0::numeric,0::numeric),
   ('item',1.2301,0.5502,0,0,0),
   ('header',0,0,3.1401,0,0),
   ('both_tax',1.2301,0.5502,3.1401,8.2193,3.6001),
   ('full_none',0,0,0,0,0),('full_item',1.2301,0.5502,0,0,0),
   ('full_header',0,0,3.1401,0,0),('full_both_tax',1.2301,0.5502,3.1401,8.2193,3.6001)
 ) v(name,d1,d2,hd,t1,t2) loop
   v_sub:=round(7*13.1700,4)-sc.d1+round(3*13.1700,4)-sc.d2;
   v_tax:=sc.t1+sc.t2; v_total:=v_sub-sc.hd+v_tax;
   insert into public.purchase_invoices(supplier_id,branch_id,currency_id,invoice_date,subtotal,discount,tax,total_amount)
     values(2,1,1,current_date,v_sub,sc.hd,v_tax,v_total) returning id into inv;
   insert into public.purchase_invoice_items(purchase_invoice_id,variant_id,warehouse_id,quantity,unit_cost,discount,tax_amount,total_cost)
     values(inv,5,1,7,13.1700,sc.d1,sc.t1,0) returning id into orig1;
   insert into public.purchase_invoice_items(purchase_invoice_id,variant_id,warehouse_id,quantity,unit_cost,discount,tax_amount,total_cost)
     values(inv,5,1,3,13.1700,sc.d2,sc.t2,0) returning id into orig2;
   perform public.post_purchase_invoice(inv);
   v_rec:=0;
   for idx in 1..(case when left(sc.name,5)='full_' then 1 else 2 end) loop
     partial_qty1:=case when left(sc.name,5)='full_' then 7 when idx=1 then 2.3333 else 4.6667 end;
     partial_qty2:=case when left(sc.name,5)='full_' then 3 when idx=1 then 1.3333 else 1.6667 end;
     hdr:=jsonb_build_object('request_id',gen_random_uuid(),'purchase_invoice_id',inv,'warehouse_id',1,
       'return_date',now(),'return_reason','PUR04 test '||sc.name,'settlement_method',
       case when sc.name in ('both_tax','full_both_tax') and idx=1 then 'CASH_REFUND' else 'SUPPLIER_CREDIT' end);
     items:=jsonb_build_array(jsonb_build_object('purchase_invoice_item_id',orig1,'quantity',partial_qty1),
       jsonb_build_object('purchase_invoice_item_id',orig2,'quantity',partial_qty2));
     saved:=public.save_purchase_return_draft(null,hdr,items); rid:=(saved->>'id')::bigint;
     q:=public.purchase_return_quote(rid);
     v_paid:=(q->>'total')::numeric;
     assert v_paid>0 and public.purchase_return_stock_available(rid), 'quote and stock '||sc.name;
     if sc.name='none' and idx=1 then
       -- Scoped stock boolean works without inventory.view or costs.view; monetary RPCs do not.
       perform set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('pur04.no_cost'),'role','authenticated')::text,true);
       assert not erp.has_permission('costs.view') and not erp.has_permission('inventory.view');
       assert public.purchase_return_stock_available(rid);
       begin perform public.purchase_return_quote(rid); raise exception 'costless quote admitted'; exception when sqlstate 'ERP16' then null; end;
       begin perform public.post_purchase_return(rid); raise exception 'costless post admitted'; exception when sqlstate 'ERP16' then null; end;
       perform set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('pur04.no_inventory'),'role','authenticated')::text,true);
       assert erp.has_permission('costs.view') and not erp.has_permission('inventory.view') and public.purchase_return_stock_available(rid);
       assert (public.purchase_return_quote(rid)->>'total')::numeric=v_paid;
       perform set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('pur04.limited'),'role','authenticated')::text,true);
       assert not erp.can_access_branch(1,true);
       begin perform public.purchase_return_quote(rid); raise exception 'cross-branch quote admitted'; exception when sqlstate 'ERP16' then null; end;
       begin perform public.purchase_return_stock_available(rid); raise exception 'cross-branch stock admitted'; exception when sqlstate 'ERP16' then null; end;
       begin perform public.post_purchase_return(rid); raise exception 'cross-branch post admitted'; exception when sqlstate 'ERP16' then null; end;
       begin perform public.purchase_return_totals(1); raise exception 'cross-branch total admitted'; exception when sqlstate 'ERP16' then null; end;
       perform set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('pur04.manager'),'role','authenticated')::text,true);
     end if;
     if sc.name in ('both_tax','full_both_tax') and idx=1 then
       -- Recover the same explicitly reserved header BEFORE any allocation.
       res:=public.get_or_create_purchase_return_refund_draft(rid); pay:=(res->>'payment_id')::bigint;
       assert (public.get_or_create_purchase_return_refund_draft(rid)->>'payment_id')::bigint=pay;
       assert not exists(select 1 from public.payment_allocations where payment_id=pay);
       begin
         perform public.save_purchase_return_draft(rid,hdr||jsonb_build_object('updated_at',saved->>'updated_at'),items);
         raise exception 'reserved return editable';
       exception when sqlstate 'ERP03' then null; end;
       begin
         update public.purchase_returns set return_reason='tampered' where id=rid;
         raise exception 'direct reserved header edit admitted';
       exception when sqlstate 'ERP03' then null; end;
       begin
         delete from public.purchase_return_items where purchase_return_id=rid;
         raise exception 'direct reserved lines deletion admitted';
       exception when sqlstate 'ERP03' then null; end;
       insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type,exchange_rate)
         values(pay,2,1,v_paid,'IN','SUPPLIER_REFUND',1) returning id into line;
       insert into public.payment_allocations(payment_id,payment_line_id,party_id,purchase_return_id,debt_currency_id,source_currency_id,
           settled_amount,source_amount,exchange_rate,allocation_type)
         values(pay,line,party,rid,1,1,v_paid-0.0001,v_paid-0.0001,1,'REFUND');
       begin perform public.post_payment(pay); raise exception 'mismatched refund posted'; exception when sqlstate 'ERP22' then null; end;
       update public.payment_allocations set settled_amount=v_paid,source_amount=v_paid where payment_id=pay;
       perform public.post_payment(pay);
       perform public.save_purchase_return_draft(rid,jsonb_build_object('refund_payment_id',pay),'[]');
       begin
         insert into public.payments(party_id,branch_id,payment_type,payment_context,payment_date)
           values(party,1,'REFUND','REGULAR_PAYMENT',now()) returning id into v_prev;
         insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type,exchange_rate)
           values(v_prev,2,1,v_paid,'IN','SUPPLIER_REFUND',1) returning id into line;
         insert into public.payment_allocations(payment_id,payment_line_id,party_id,purchase_return_id,debt_currency_id,source_currency_id,
             settled_amount,source_amount,exchange_rate,allocation_type)
           values(v_prev,line,party,rid,1,1,v_paid,v_paid,1,'REFUND');
         raise exception 'duplicate supplier refund admitted';
       exception when sqlstate 'ERP18' then null; end;
     end if;
     res:=public.post_purchase_return(rid);
     assert (res->>'total_credit')::numeric=v_paid,'post and quote differ';
     assert exists(select 1 from public.purchase_returns r where r.id=rid and r.status='POSTED' and r.subtotal=v_paid);
     if sc.name in ('both_tax','full_both_tax') and idx=1 then
       assert (select sum(a.settled_amount) from public.payment_allocations a where a.payment_id=pay and a.purchase_return_id=rid)=v_paid;
     end if;
     v_rec:=v_rec+v_paid;
   end loop;
   assert abs(v_rec-v_total)<=0.0001,format('two returns not equal to original %s; %s <> %s',sc.name,v_rec,v_total);
   -- A fully returned original line cannot be returned a third time.
   begin
     perform public.save_purchase_return_draft(null,hdr||jsonb_build_object('request_id',gen_random_uuid()),items);
     raise exception 'excess return admitted';
   exception when sqlstate 'ERP22' then null; end;
   perform set_config('pur04.result_'||sc.name,format('posted=%s expected=%s',v_rec,v_total),true);
 end loop;
 select coalesce(sum(t.total),0) into v_after from public.purchase_return_totals(1) t where t.currency_id=1;
 assert v_after>v_before;
end $test$;
reset role;
select current_setting('pur04.result_none') no_discount,current_setting('pur04.result_item') item_discount,
 current_setting('pur04.result_header') header_discount,current_setting('pur04.result_both_tax') both_discount_tax,
 current_setting('pur04.result_full_none') full_no_discount,current_setting('pur04.result_full_item') full_item_discount,
 current_setting('pur04.result_full_header') full_header_discount,current_setting('pur04.result_full_both_tax') full_both_discount_tax,
 'SQL assertions passed' as result;
rollback;
