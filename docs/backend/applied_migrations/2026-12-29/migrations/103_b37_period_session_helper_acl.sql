do $guard$ begin
  if not exists(select 1 from pg_proc where oid='erp.assert_period_open(date)'::regprocedure and md5(replace(prosrc,chr(13),''))='0c32ec87d2a23546ad8f02bf9d4ccfc3' and proacl::text='{postgres=X/postgres,authenticated=X/postgres,service_role=X/postgres}') then raise exception 'Unexpected baseline for erp.assert_period_open(date)'; end if;
  if not exists(select 1 from pg_proc where oid='erp.assert_session_open(bigint)'::regprocedure and md5(replace(prosrc,chr(13),''))='0de4497d761c0563307d2a43021028e7' and proacl is null) then raise exception 'Unexpected baseline for erp.assert_session_open(bigint)'; end if;
  if not exists(select 1 from pg_proc where oid='erp.assert_session_owner(bigint,bigint)'::regprocedure and md5(replace(prosrc,chr(13),''))='8e033ca3e4a124ee3c79a0f4bfce1a64' and proacl::text='{postgres=X/postgres,authenticated=X/postgres,service_role=X/postgres}') then raise exception 'Unexpected baseline for erp.assert_session_owner(bigint,bigint)'; end if;
  if not exists(select 1 from pg_proc where oid='erp.period_for(date)'::regprocedure and md5(replace(prosrc,chr(13),''))='958b5042324234dafd0ea76e8a4aa165' and proacl is null) then raise exception 'Unexpected baseline for erp.period_for(date)'; end if;
end $guard$;
revoke execute on function erp.assert_period_open(date) from public, anon, authenticated;
grant execute on function erp.assert_period_open(date) to service_role;
revoke execute on function erp.assert_session_open(bigint) from public, anon, authenticated;
grant execute on function erp.assert_session_open(bigint) to service_role;
revoke execute on function erp.assert_session_owner(bigint,bigint) from public, anon, authenticated;
grant execute on function erp.assert_session_owner(bigint,bigint) to service_role;
revoke execute on function erp.period_for(date) from public, anon, authenticated;
grant execute on function erp.period_for(date) to service_role;
notify pgrst,'reload schema';
