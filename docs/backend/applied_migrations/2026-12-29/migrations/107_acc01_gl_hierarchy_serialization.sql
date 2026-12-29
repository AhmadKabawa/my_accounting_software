do $baseline$ begin
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='erp.gl_account_guard()'::regprocedure)='1c7c30239a7e508721423c3000707b4e', 'Existing GL guard baseline changed';
  assert to_regclass('erp.gl_hierarchy_write_lock') is null;
end $baseline$;

lock table public.gl_accounts in share row exclusive mode;

create table erp.gl_hierarchy_write_lock (
  singleton boolean primary key default true check(singleton),
  generation bigint not null default 0
);
insert into erp.gl_hierarchy_write_lock default values;
alter table erp.gl_hierarchy_write_lock enable row level security;
revoke all on erp.gl_hierarchy_write_lock from public,anon,authenticated;

create function erp.lock_gl_hierarchy_write() returns trigger
language plpgsql volatile security definer set search_path='' as $lock$
begin
  -- A written row serializes mutations and also detects an obsolete
  -- REPEATABLE READ / SERIALIZABLE snapshot via SQLSTATE 40001.
  update erp.gl_hierarchy_write_lock set generation=generation+1 where singleton;
  if not found then raise exception 'GL hierarchy lock row missing'; end if;
  return null;
end $lock$;

create function erp.assert_gl_hierarchy_acyclic() returns void
language plpgsql volatile security definer set search_path='' as $validate$
begin
  if exists (
    with recursive ancestor(leaf,ancestor_id,parent_id) as (
      select c.id,p.id,p.parent_id from public.gl_accounts c join public.gl_accounts p on p.id=c.parent_id
      union
      select a.leaf,p.id,p.parent_id from ancestor a join public.gl_accounts p on p.id=a.parent_id
    )
    select 1 from ancestor where leaf=ancestor_id
  ) then
    perform erp.raise_err('ERP14','GL_PARENT_CYCLE','Account hierarchy cannot contain a cycle','GL_PARENT_CYCLE');
  end if;
end $validate$;

create function erp.validate_gl_hierarchy_write() returns trigger
language plpgsql volatile security definer set search_path='' as $validate$
begin
  perform erp.assert_gl_hierarchy_acyclic();
  return null;
end $validate$;

-- Refuse adoption if legacy rows contain a cycle. Keep the existing
-- GL_PARENT_POSTABLE row guard and self-parent CHECK intact.
select erp.assert_gl_hierarchy_acyclic();
create trigger acc01_serialize_gl_hierarchy before insert or update of parent_id,is_postable on public.gl_accounts
for each statement execute function erp.lock_gl_hierarchy_write();
create trigger acc01_validate_gl_hierarchy after insert or update of parent_id on public.gl_accounts
for each statement execute function erp.validate_gl_hierarchy_write();
revoke execute on function erp.lock_gl_hierarchy_write(),erp.assert_gl_hierarchy_acyclic(),erp.validate_gl_hierarchy_write()
  from public,anon,authenticated;
notify pgrst,'reload schema';
