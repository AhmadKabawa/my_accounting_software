-- Read-only RLS regression for migration 57, run inside the same rollback
-- transaction after 57 and before any count. Explicit fixture required:
-- SELECT set_config('pos.test.open_session','<open POS session id>',true);
-- Do not run against a random or newly created team shift.
do $$
declare v_session bigint:=nullif(current_setting('pos.test.open_session',true),'')::bigint;
  v_user uuid; v_journals jsonb; v_accounts jsonb;
begin
  if v_session is null then raise exception 'Explicit open-session fixture required'; end if;
  select cashier_user_id into v_user from public.pos_sessions
    where id=v_session and status='OPEN';
  if v_user is null or exists(select 1 from erp.pos_count_attempts where session_id=v_session) then
    raise exception 'Fixture must be open and uncounted';
  end if;
  select jsonb_agg(j.id) into v_journals from public.journal_entries j
    join public.payments p on j.source_type='PAYMENT' and j.source_id=p.id
    where p.pos_session_id=v_session;
  if v_journals is null then raise exception 'Fixture must have posted payment journals'; end if;
  select jsonb_agg(distinct l.gl_account_id) into v_accounts
    from public.journal_entry_lines l
    where l.journal_entry_id in (select value::bigint from jsonb_array_elements_text(v_journals));
  if v_accounts is null then raise exception 'Fixture must have journal lines'; end if;
  perform set_config('pos.test.journal_ids',v_journals::text,true);
  perform set_config('pos.test.gl_ids',v_accounts::text,true);
  perform set_config('request.jwt.claim.sub',v_user::text,true);
end $$;
set local role authenticated;
do $$
begin
  if exists(select 1 from public.journal_entries
    where id in (select value::bigint from jsonb_array_elements_text(current_setting('pos.test.journal_ids')::jsonb))) then
    raise exception 'Blind-count regression: visible journal headers';
  end if;
  if exists(select 1 from public.journal_entry_lines
    where journal_entry_id in (select value::bigint from jsonb_array_elements_text(current_setting('pos.test.journal_ids')::jsonb))) then
    raise exception 'Blind-count regression: direct journal lines visible';
  end if;
  if exists(select 1 from public.v_account_balances
    where gl_account_id in (select value::bigint from jsonb_array_elements_text(current_setting('pos.test.gl_ids')::jsonb))) then
    raise exception 'Blind-count regression: misleading partial GL balances';
  end if;
end $$;
reset role;
