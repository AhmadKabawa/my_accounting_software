-- Exact cleanup of PUR04 REST test batch t_jwt_pur04_7aeaf37b. Run only on test project mgtkjmkaydqrugvhplci after logout.
-- Never run against production. Disable only named immutable-history guards in one transaction;
-- validate exact fixture ownership and references before any DELETE. Do not rewind shared numbering sequences.
begin;
set local lock_timeout='5s'; set local statement_timeout='90s';
do $cleanup$
declare
 batch constant text:='t_jwt_pur04_7aeaf37b'; manager_uid constant uuid:='20df7a47-66f0-4a74-ba62-95f076a5e0d9';
 actors constant uuid[]:=array['20df7a47-66f0-4a74-ba62-95f076a5e0d9'::uuid,'85f51421-2c22-477d-8e8b-8b8ecacfa871'::uuid,'5f4cd3d0-6de6-4a72-8fc4-448ce2d222ec'::uuid,'fc9aed7f-ed39-4a89-9dd7-c0b3a900041a'::uuid]; tags constant text[]:=array['t_jwt_pur04_7aeaf37b_manager','t_jwt_pur04_7aeaf37b_limited','t_jwt_pur04_7aeaf37b_no_cost','t_jwt_pur04_7aeaf37b_no_inventory'];
 supp bigint; supplier_party bigint; ptype bigint; product bigint; variant bigint;
 invoices bigint[]; returns bigint[]; pays bigint[]; journals bigint[];
 actor record; a_role bigint; audit_before bigint; removed bigint;
begin
 assert left(batch,12)='t_jwt_pur04_';
 assert cardinality(actors)=4;
 if (select count(*) from auth.users u where u.id=any(actors) and u.email=any(array(select x||'@example.invalid' from unnest(tags) x)))<>4
   or (select count(*) from public.users u where u.id=any(actors) and u.username=any(tags) and u.email=u.username||'@example.invalid')<>4 then
   raise exception 'temporary actor identity mismatch';
 end if;
 perform set_config('request.jwt.claims','{"sub":"e509914b-a309-4da1-8dab-210860c32e35","role":"authenticated"}',true);
 perform erp.sys_begin();
 select t.id into ptype from public.product_types t where t.code=batch||'type' and t.name=batch||' type';
 select p.id into product from public.products p where p.slug=batch||'-product' and p.name=batch||' product' and p.product_type_id=ptype;
 select v.id into variant from public.product_variants v where v.product_id=product and v.sku=batch||'-sku';
 select p.id into supplier_party from public.parties p where p.name=batch||' supplier';
 select s.id into supp from public.suppliers s where s.party_id=supplier_party;
 select coalesce(array_agg(i.id),'{}'::bigint[]) into invoices from public.purchase_invoices i
   where i.created_by=manager_uid and i.supplier_id=supp and i.notes=batch;
 select coalesce(array_agg(r.id),'{}'::bigint[]) into returns from public.purchase_returns r
   where r.created_by=manager_uid and left(r.return_reason,length(batch))=batch;
 select coalesce(array_agg(p.id),'{}'::bigint[]) into pays from public.payments p where p.created_by=manager_uid
   and (p.party_id=supplier_party or exists(select 1 from erp.purchase_return_refund_drafts m
     where m.payment_id=p.id and m.return_id=any(returns)));
 if cardinality(invoices)>2 or cardinality(returns)>6 or cardinality(pays)>3 then
   raise exception 'unexpected fixture document count';
 end if;
 if exists(select 1 from public.purchase_invoices i where i.supplier_id=supp and not(i.id=any(invoices)))
  or exists(select 1 from public.purchase_returns r where r.purchase_invoice_id=any(invoices) and not(r.id=any(returns)))
  or exists(select 1 from public.purchase_invoice_items l where l.variant_id=variant and not(l.purchase_invoice_id=any(invoices)))
  or exists(select 1 from public.purchase_return_items l where l.variant_id=variant and not(l.purchase_return_id=any(returns)))
  or exists(select 1 from public.products p where p.product_type_id=ptype and p.id<>product)
  or exists(select 1 from public.product_variants v where v.product_id=product and v.id<>variant)
  or exists(select 1 from public.payment_allocations a where (a.purchase_return_id=any(returns) or a.purchase_invoice_id=any(invoices))
       and not(a.payment_id=any(pays)))
  or exists(select 1 from public.payment_allocations a where a.payment_id=any(pays) and
       (a.sale_id is not null or a.sales_return_id is not null or a.purchase_invoice_id is not null or not(a.purchase_return_id=any(returns))))
  or exists(select 1 from public.stock_movements m where m.variant_id=variant and not
       ((m.reference_type='PURCHASE' and m.reference_id=any(invoices)) or
        (m.reference_type='PURCHASE_RETURN' and m.reference_id=any(returns))))
  or exists(select 1 from public.party_ledger_entries e where e.party_id=supplier_party and not
       ((e.source_type='PURCHASE' and e.source_id=any(invoices)) or (e.source_type='PURCHASE_RETURN' and e.source_id=any(returns))
       or(e.source_type='PAYMENT' and e.source_id=any(pays))))
  or exists(select 1 from public.stock_movements m where m.reference_type='PURCHASE_RETURN' and m.reference_id=any(returns) and m.variant_id is distinct from variant)
  or exists(select 1 from public.party_ledger_entries e where (e.source_type='PURCHASE_RETURN' and e.source_id=any(returns)) and e.party_id is distinct from supplier_party)
  then raise exception 'nonfixture reference found; stop cleanup'; end if;
 -- Check nonfixture source existing draft probes never posted, avoid removing unrelated accounting.
 if exists(select 1 from public.purchase_returns r where r.id=any(returns) and not(r.purchase_invoice_id=any(invoices))
     and r.status<>'DRAFT') then raise exception 'shared invoice draft unexpectedly posted'; end if;
 if exists(select 1 from public.payments p where p.id=any(pays) and p.party_id is distinct from supplier_party
     and p.status<>'DRAFT') then raise exception 'shared supplier voucher unexpectedly posted'; end if;
 select coalesce(array_agg(j.id),'{}'::bigint[]) into journals from public.journal_entries j where
   (j.source_type='PURCHASE' and j.source_id=any(invoices))
   or (j.source_type='PURCHASE_RETURN' and j.source_id=any(returns))
   or (j.source_type='PAYMENT' and j.source_id=any(pays));
 if exists(select 1 from public.journal_entries j where j.id=any(journals) and j.created_by is distinct from manager_uid)
 then raise exception 'unknown journal owner'; end if;
 if exists(select 1 from public.financial_transactions f where f.reference_type='PAYMENT' and f.reference_id=any(pays)
     and f.created_by is distinct from manager_uid) then raise exception 'unknown cash transaction owner'; end if;
 -- Locks acquired by ALTER TABLE are held to commit; any exception rolls back data and trigger state.
 alter table public.financial_transactions disable trigger trg_append_only;
 alter table public.stock_movements disable trigger trg_append_only;
 alter table public.party_ledger_entries disable trigger trg_append_only;
 alter table public.journal_entries disable trigger trg_protect_posted;
 alter table public.purchase_returns disable trigger trg_protect_posted;
 alter table public.purchase_invoices disable trigger trg_protect_posted;
 alter table public.payments disable trigger trg_protect_posted;
 delete from public.financial_transactions f where f.reference_type='PAYMENT' and f.reference_id=any(pays) and f.created_by=manager_uid;
 delete from public.stock_movements m where m.variant_id=variant and
   ((m.reference_type='PURCHASE' and m.reference_id=any(invoices)) or (m.reference_type='PURCHASE_RETURN' and m.reference_id=any(returns)));
 delete from public.party_ledger_entries e where e.party_id=supplier_party and
   ((e.source_type='PURCHASE' and e.source_id=any(invoices)) or (e.source_type='PURCHASE_RETURN' and e.source_id=any(returns))
     or (e.source_type='PAYMENT' and e.source_id=any(pays)));
 delete from public.journal_entries j where j.id=any(journals) and j.created_by=manager_uid;
 delete from public.payment_allocations a where a.payment_id=any(pays);
 delete from erp.purchase_return_refund_drafts m where m.return_id=any(returns) and m.payment_id=any(pays);
 delete from public.purchase_returns r where r.id=any(returns) and r.created_by=manager_uid;
 delete from public.payments p where p.id=any(pays) and p.created_by=manager_uid;
 delete from public.purchase_invoices i where i.id=any(invoices) and i.created_by=manager_uid;
 delete from public.inventory_balances b where b.variant_id=variant;
 delete from public.product_variants v where v.id=variant and v.sku=batch||'-sku';
 delete from public.products p where p.id=product and p.slug=batch||'-product';
 delete from public.product_types t where t.id=ptype and t.code=batch||'type';
 delete from public.suppliers s where s.id=supp and s.party_id=supplier_party;
 delete from public.parties p where p.id=supplier_party and p.name=batch||' supplier';
 alter table public.financial_transactions enable trigger trg_append_only;
 alter table public.stock_movements enable trigger trg_append_only;
 alter table public.party_ledger_entries enable trigger trg_append_only;
 alter table public.journal_entries enable trigger trg_protect_posted;
 alter table public.purchase_returns enable trigger trg_protect_posted;
 alter table public.purchase_invoices enable trigger trg_protect_posted;
 alter table public.payments enable trigger trg_protect_posted;
 lock table public.audit_logs in access exclusive mode;
 select count(*) into audit_before from public.audit_logs where user_id=any(actors);
 alter table public.audit_logs disable trigger trg_append_only;
 delete from public.audit_logs where user_id=any(actors);
 get diagnostics removed=row_count;
 alter table public.audit_logs enable trigger trg_append_only;
 assert removed=audit_before;
 for actor in select u.id,u.username,e.id employee_id,e.party_id from public.users u
   join public.employees e on e.id=u.employee_id and e.employee_code=u.username
   where u.id=any(actors) and u.username=any(tags)
 loop
   if not exists(select 1 from public.parties p where p.id=actor.party_id and p.name=actor.username) then
     raise exception 'actor party mismatch';
   end if;
   delete from public.user_branch_access where user_id=actor.id;
   delete from public.user_roles where user_id=actor.id;
   delete from public.users where id=actor.id and username=actor.username;
   delete from public.employees where id=actor.employee_id and employee_code=actor.username;
   delete from public.parties where id=actor.party_id and name=actor.username;
   delete from auth.users where id=actor.id and email=actor.username||'@example.invalid';
   select r.id into a_role from public.roles r where r.code=actor.username and r.name=actor.username and not r.is_system_role;
   if a_role is not null then
     if exists(select 1 from public.user_roles where role_id=a_role) then raise exception 'unexpected role assignment'; end if;
     delete from public.role_permissions where role_id=a_role;
     delete from public.roles where id=a_role;
   end if;
 end loop;
 assert not exists(select 1 from public.users where id=any(actors));
 assert not exists(select 1 from auth.users where id=any(actors));
 assert not exists(select 1 from public.purchase_returns where id=any(returns));
 assert not exists(select 1 from public.purchase_invoices where id=any(invoices));
 assert not exists(select 1 from public.payments where id=any(pays));
 assert not exists(select 1 from public.journal_entries where id=any(journals));
 assert not exists(select 1 from public.product_variants where id=variant);
 perform set_config('pur04.cleanup_result',jsonb_build_object('actors',cardinality(actors),'invoices',invoices,'returns',returns,
    'payments',pays,'journals',journals,'audit_rows',removed,'fixture_variant',variant)::text,true);
end $cleanup$;
select current_setting('pur04.cleanup_result')::jsonb evidence;
commit;
select not exists(select 1 from auth.users where id=any(array['20df7a47-66f0-4a74-ba62-95f076a5e0d9'::uuid,'85f51421-2c22-477d-8e8b-8b8ecacfa871'::uuid,'5f4cd3d0-6de6-4a72-8fc4-448ce2d222ec'::uuid,'fc9aed7f-ed39-4a89-9dd7-c0b3a900041a'::uuid])) auth_removed,
 not exists(select 1 from public.users where id=any(array['20df7a47-66f0-4a74-ba62-95f076a5e0d9'::uuid,'85f51421-2c22-477d-8e8b-8b8ecacfa871'::uuid,'5f4cd3d0-6de6-4a72-8fc4-448ce2d222ec'::uuid,'fc9aed7f-ed39-4a89-9dd7-c0b3a900041a'::uuid])) users_removed,
 not exists(select 1 from public.products where slug='t_jwt_pur04_7aeaf37b-product') product_removed,
 not exists(select 1 from public.purchase_returns where created_by='20df7a47-66f0-4a74-ba62-95f076a5e0d9' and left(return_reason,length('t_jwt_pur04_7aeaf37b'))='t_jwt_pur04_7aeaf37b') returns_removed,
 (select bool_and(t.tgenabled='O') and count(*)=8 from pg_trigger t join pg_class c on c.oid=t.tgrelid join pg_namespace n on n.oid=c.relnamespace
  where n.nspname='public' and ((c.relname in ('financial_transactions','stock_movements','party_ledger_entries','audit_logs') and t.tgname='trg_append_only')
    or (c.relname in ('journal_entries','purchase_returns','purchase_invoices','payments') and t.tgname='trg_protect_posted'))) guards_restored;
