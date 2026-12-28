begin;
set local lock_timeout='5s';

drop function public.org_pos_save_terminal(bigint,bigint,uuid,text,text,bigint,bigint,bigint,uuid);
drop function public.org_pos_set_assignment(bigint,bigint,uuid,text);
drop function public.org_pos_set_terminal_status(bigint,bigint,boolean);
drop function public.org_pos_cashiers(bigint,bigint,text,text,text,boolean,integer,integer);
drop function public.org_pos_terminals(bigint,text,text,text,boolean,integer,integer);

drop policy org_pos_assignment_read on public.user_pos_terminals;
drop policy org_pos_assignment_insert on public.user_pos_terminals;
drop policy org_pos_assignment_update on public.user_pos_terminals;
drop policy org_pos_assignment_delete on public.user_pos_terminals;
drop trigger trg_org_pos_assignment_guard on public.user_pos_terminals;
drop trigger trg_org_pos_terminal_guard on public.pos_terminals;
drop function erp.org_pos_assignment_guard();
drop function erp.org_pos_terminal_guard();
drop function erp.org_pos_terminal_visible(bigint,boolean);
drop function erp.org_pos_user_eligible(uuid,bigint);
drop function erp.org_pos_require_branch(bigint);

CREATE OR REPLACE FUNCTION public.pos_open_shift(p_uuid uuid, p_terminal bigint, p_opening jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.pos_terminals; s public.pos_sessions; a record; j jsonb;
        n numeric; v_count integer; v_seen bigint[]:='{}';
begin
  if auth.uid() is null or p_uuid is null or jsonb_typeof(p_opening) is distinct from 'array' then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid opening counts');
  end if;
  perform erp.require_perm(array['pos.session']);
  select * into t from public.pos_terminals where id=p_terminal and is_active;
  if t.id is null or not exists(select 1 from public.user_pos_terminals
      where user_id=auth.uid() and pos_terminal_id=t.id) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','نقطة البيع غير مسندة أو غير فعالة');
  end if;
  perform erp.require_branch(t.branch_id);
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('pos-open:'||auth.uid()::text,0));
  select * into s from public.pos_sessions where uuid=p_uuid for update;
  if s.id is not null then
    if s.cashier_user_id is distinct from auth.uid() or s.pos_terminal_id<>p_terminal
       or s.status<>'OPEN' then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','Invalid opening identity');
    end if;
    if jsonb_array_length(p_opening)<>(select count(*) from public.pos_session_balances where pos_session_id=s.id)
       or exists(select 1 from public.pos_session_balances b where b.pos_session_id=s.id
          and (select count(*) from jsonb_array_elements(p_opening) e
             where (e->>'currency_id')::bigint=b.currency_id and
                   erp.pos_number(e->>'amount',true)=b.opening_amount)<>1) then
      perform erp.raise_err('ERP22','INVALID_STATE','Opening UUID already used with different counts');
    end if;
    return jsonb_build_object('session_id',s.id,'status',s.status);
  end if;
  if exists(select 1 from public.pos_sessions where cashier_user_id=auth.uid() and status='OPEN') then
    perform erp.raise_err('ERP22','INVALID_STATE','لديك وردية مفتوحة');
  end if;
  select count(*) into v_count from erp.pos_tender_accounts(t.id) where account_type='CASH';
  if v_count=0 or jsonb_array_length(p_opening)<>v_count then
    perform erp.raise_err('ERP22','INVALID_STATE','Opening count required for every cash currency');
  end if;
  perform set_config('erp.pos_open_v57',p_uuid::text,true);
  insert into public.pos_sessions(uuid,pos_terminal_id,cashier_user_id,opened_at)
    values(p_uuid,t.id,auth.uid(),now()) returning * into s;
  for j in select value from jsonb_array_elements(p_opening) loop
    select * into a from erp.pos_tender_accounts(t.id)
      where account_type='CASH' and currency_id=(j->>'currency_id')::bigint;
    if a.account_id is null or a.currency_id=any(v_seen) then
      perform erp.raise_err('ERP22','INVALID_STATE','Invalid or duplicate opening currency');
    end if;
    v_seen:=array_append(v_seen,a.currency_id);
    n:=erp.pos_number(j->>'amount',true);
    insert into public.pos_session_balances(pos_session_id,currency_id,opening_amount)
      values(s.id,a.currency_id,n);
  end loop;
  perform set_config('erp.pos_open_v57','',true);
  return jsonb_build_object('session_id',s.id,'status',s.status);
end $function$;

commit;
