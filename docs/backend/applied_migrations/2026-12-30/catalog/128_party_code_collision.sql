-- mgtkjmkaydqrugvhplci test only. Sequences advance even after rollback.
-- Single transaction: two clients' sequential saves, no concurrent-commit claim.
begin;
set local lock_timeout='2s';
set local statement_timeout='15s';
do $collision$
declare
  actor uuid; kind text; field_name text; suggestion text; replacement text;
  first_save jsonb; body jsonb; conflict_name text; prefix text:='probe128_'||gen_random_uuid()::text;
begin
  select u.id into strict actor from public.users u join public.user_roles ur on ur.user_id=u.id
    join public.roles r on r.id=ur.role_id
    where r.code='SUPER_ADMIN' and r.is_active and u.is_active order by u.id limit 1;
  perform set_config('request.jwt.claim.sub',actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  set local role authenticated;
  foreach kind in array array['CUSTOMER','SUPPLIER'] loop
    field_name:=lower(kind)||'_code';
    suggestion:=public.suggest_party_role_code(lower(kind));
    if suggestion is null or suggestion !~ ('^'||left(kind,3)||'-[0-9]+$') then
      raise exception 'Unexpected suggestion shape';
    end if;
    body:=jsonb_build_object('party_type','PERSON','name',prefix||kind||'_manual');
    first_save:=public.save_party_role(null,body,kind,null,jsonb_build_object(field_name,suggestion));
    if first_save->>'role_id' is null then raise exception 'First save has no role'; end if;
    body:=jsonb_build_object('party_type','PERSON','name',prefix||kind||'_editor');
    begin
      perform public.save_party_role(null,body,kind,null,jsonb_build_object(field_name,suggestion));
      raise exception 'Suggested code was reusable after manual save';
    exception when unique_violation then
      get stacked diagnostics conflict_name=constraint_name;
      if conflict_name is distinct from lower(kind)||'s_'||field_name||'_key' then
        raise exception 'Unexpected unique violation';
      end if;
    end;
    if exists(select from public.parties where name=body->>'name') then
      raise exception 'Rejected save left a party behind';
    end if;
    -- Simulate a lost suggestion response, then retain the editor data for the replacement.
    perform public.suggest_party_role_code(kind);
    replacement:=public.suggest_party_role_code(kind);
    if replacement is null or replacement=suggestion then raise exception 'Retry reused occupied code'; end if;
    perform public.save_party_role(null,body,kind,null,jsonb_build_object(field_name,replacement));
    if (select count(*) from public.parties where name=body->>'name')<>1 then
      raise exception 'Retry did not keep one party';
    end if;
  end loop;
  begin
    perform public.suggest_party_role_code('OWNER');
    raise exception 'Unsupported role accepted';
  exception when sqlstate 'ERP22' then null;
  end;
  reset role;
end $collision$;
select 'CUSTOMER_SUPPLIER_COLLISION_23505_AND_RETRY_PASS' as outcome;
rollback;
