-- B-37 phase 1: explicit ACL hardening of eight proven internal helpers; no body changes.
-- Live baseline includes default PUBLIC execute (proacl NULL), no lib RPC references, no invoker
-- callers, views, RLS policies or column defaults. Keep postgres/explicit service_role access.
do $guard$ begin
  if not exists(select 1 from pg_proc where oid='erp.apply_purchase_cost(bigint,numeric,numeric)'::regprocedure and md5(replace(prosrc,chr(13),''))='18967582d31428a6f4930db5ce0a6e33' and proacl is null) then raise exception 'B37 baseline changed: erp.apply_purchase_cost(bigint,numeric,numeric)'; end if;
  if not exists(select 1 from pg_proc where oid='erp.doc_due_paid(text,bigint)'::regprocedure and md5(replace(prosrc,chr(13),''))='44da0f56a8072541afa924b8b9983247' and proacl is null) then raise exception 'B37 baseline changed: erp.doc_due_paid(text,bigint)'; end if;
  if not exists(select 1 from pg_proc where oid='erp.gl(text,bigint)'::regprocedure and md5(replace(prosrc,chr(13),''))='a6fff0114598b652308d6c2151dc3f4c' and proacl is null) then raise exception 'B37 baseline changed: erp.gl(text,bigint)'; end if;
  if not exists(select 1 from pg_proc where oid='erp.ledger_add(bigint,bigint,text,numeric,numeric,text,bigint,timestamp with time zone)'::regprocedure and md5(replace(prosrc,chr(13),''))='562152d27a34add7592b39aa030c880a' and proacl is null) then raise exception 'B37 baseline changed: erp.ledger_add(bigint,bigint,text,numeric,numeric,text,bigint,timestamp with time zone)'; end if;
  if not exists(select 1 from pg_proc where oid='erp.refresh_payment_status(text,bigint)'::regprocedure and md5(replace(prosrc,chr(13),''))='173f2889c5c1fb2cd2606a3b8c0e0ab4' and proacl is null) then raise exception 'B37 baseline changed: erp.refresh_payment_status(text,bigint)'; end if;
  if not exists(select 1 from pg_proc where oid='erp.reverse_journal(bigint,date,text)'::regprocedure and md5(replace(prosrc,chr(13),''))='f43eec4bda3acfc54ed9ff9b90321d1c' and proacl is null) then raise exception 'B37 baseline changed: erp.reverse_journal(bigint,date,text)'; end if;
  if not exists(select 1 from pg_proc where oid='erp.stock_move(bigint,bigint,text,numeric,numeric,bigint,text,bigint,bigint,timestamp with time zone,text)'::regprocedure and md5(replace(prosrc,chr(13),''))='e52a069e04772cee9cdde3765ddcca4c' and proacl is null) then raise exception 'B37 baseline changed: erp.stock_move(bigint,bigint,text,numeric,numeric,bigint,text,bigint,bigint,timestamp with time zone,text)'; end if;
  if not exists(select 1 from pg_proc where oid='erp.variant_cost_base(bigint)'::regprocedure and md5(replace(prosrc,chr(13),''))='518dda66296f5aae73908ac453a57344' and proacl is null) then raise exception 'B37 baseline changed: erp.variant_cost_base(bigint)'; end if;
end $guard$;
revoke execute on function erp.apply_purchase_cost(bigint,numeric,numeric) from public, anon, authenticated;
grant execute on function erp.apply_purchase_cost(bigint,numeric,numeric) to service_role;
revoke execute on function erp.doc_due_paid(text,bigint) from public, anon, authenticated;
grant execute on function erp.doc_due_paid(text,bigint) to service_role;
revoke execute on function erp.gl(text,bigint) from public, anon, authenticated;
grant execute on function erp.gl(text,bigint) to service_role;
revoke execute on function erp.ledger_add(bigint,bigint,text,numeric,numeric,text,bigint,timestamp with time zone) from public, anon, authenticated;
grant execute on function erp.ledger_add(bigint,bigint,text,numeric,numeric,text,bigint,timestamp with time zone) to service_role;
revoke execute on function erp.refresh_payment_status(text,bigint) from public, anon, authenticated;
grant execute on function erp.refresh_payment_status(text,bigint) to service_role;
revoke execute on function erp.reverse_journal(bigint,date,text) from public, anon, authenticated;
grant execute on function erp.reverse_journal(bigint,date,text) to service_role;
revoke execute on function erp.stock_move(bigint,bigint,text,numeric,numeric,bigint,text,bigint,bigint,timestamp with time zone,text) from public, anon, authenticated;
grant execute on function erp.stock_move(bigint,bigint,text,numeric,numeric,bigint,text,bigint,bigint,timestamp with time zone,text) to service_role;
revoke execute on function erp.variant_cost_base(bigint) from public, anon, authenticated;
grant execute on function erp.variant_cost_base(bigint) to service_role;
notify pgrst,'reload schema';
