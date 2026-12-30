-- Each part runs on the authorized test project in a separate connection or transaction.
-- Session A: hold the advisory lock using a synthetic party ID with no business row.
begin;
set local statement_timeout='28s';
select pg_advisory_xact_lock(pg_catalog.hashtextextended('save_party_role:-118000093',0));
select pg_backend_pid() as pid,statement_timestamp() as began_holding,pg_sleep(19),clock_timestamp() as finished_holding;
rollback;

-- Session B: while A holds the lock, start a transaction and run the candidate without
-- its outer delimiters, then run the first fixture DO block from the role SQL tests.
-- Run the following assertion and ROLLBACK the outer transaction.
set local lock_timeout='900ms';
set local role authenticated;
do $contention$
declare
  actor text := current_setting('closeout.owner_actors')::jsonb->>0;
begin
  perform set_config('request.jwt.claim.sub',actor,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  begin
    perform public.save_party_role(-118000093,null,'OWNER',null,'{}',null);
    raise exception 'Expected lock timeout while connection A holds the advisory lock';
  exception when lock_not_available then null;
  end;
end $contention$;
reset role;
select 'OWNER_SAVE_RPC_CONTENDED' as outcome, pg_backend_pid() as pid,
  transaction_timestamp() as began, clock_timestamp() as finished;
rollback;

-- After A releases the lock, start a new transaction in B, run the same candidate and
-- first fixture DO block, then run this assertion and ROLLBACK.
set local lock_timeout='900ms';
set local role authenticated;
do $contention$
declare
  actor text := current_setting('closeout.owner_actors')::jsonb->>0;
  error_detail text;
begin
  perform set_config('request.jwt.claim.sub',actor,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  begin
    perform public.save_party_role(-118000093,null,'OWNER',null,'{}',null);
    raise exception 'Expected missing-party ERP22 after the advisory lock is released';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics error_detail=pg_exception_detail;
    if error_detail is distinct from 'party_id=-118000093' then raise; end if;
  end;
end $contention$;
reset role;
select 'OWNER_SAVE_RPC_CONTINUED_AFTER_RELEASE' as outcome, pg_backend_pid() as pid,
  transaction_timestamp() as began, clock_timestamp() as finished;
rollback;
