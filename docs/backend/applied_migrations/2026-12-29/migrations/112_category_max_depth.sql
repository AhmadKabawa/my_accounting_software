do $baseline$ begin
 assert to_regclass('erp.category_tree_write_lock') is null;
 assert exists(select 1 from pg_trigger where tgrelid='public.categories'::regclass and tgname='trg_categories_no_cycle' and tgenabled='O');
end $baseline$;

lock table public.categories in share row exclusive mode;
create table erp.category_tree_write_lock(singleton boolean primary key default true check(singleton),generation bigint not null default 0);
insert into erp.category_tree_write_lock default values;
alter table erp.category_tree_write_lock enable row level security;
revoke all on erp.category_tree_write_lock from public,anon,authenticated;
create function erp.lock_category_tree_write() returns trigger
language plpgsql volatile security definer set search_path='' as $lock$
begin
 update erp.category_tree_write_lock set generation=generation+1 where singleton;
 if not found then raise exception 'Category tree lock row missing';end if;
 return null;
end $lock$;
create function erp.assert_category_depth() returns void
language plpgsql volatile security definer set search_path='' as $check$
declare visited bigint; max_depth int;
begin
 with recursive tree(id,depth) as (
   select c.id,1 from public.categories c where c.parent_id is null
   union all
   select c.id,t.depth+1 from tree t join public.categories c on c.parent_id=t.id where t.depth<7
 )
 select count(*),coalesce(max(depth),0) into visited,max_depth from tree;
 if max_depth>6 then
   perform erp.raise_err('ERP22','INVALID_STATE','Category hierarchy cannot exceed six levels','CATEGORY_MAX_DEPTH');
 end if;
 if visited<>(select count(*) from public.categories) then
   perform erp.raise_err('ERP22','INVALID_STATE','Category hierarchy must be rooted and acyclic','CATEGORY_TREE_INVALID');
 end if;
end $check$;
create function erp.validate_category_depth_write() returns trigger
language plpgsql volatile security definer set search_path='' as $check$
begin perform erp.assert_category_depth();return null;end $check$;
select erp.assert_category_depth();
create trigger category_depth_serialize before insert or update of parent_id on public.categories
for each statement execute function erp.lock_category_tree_write();
create trigger category_depth_validate after insert or update of parent_id on public.categories
for each statement execute function erp.validate_category_depth_write();
revoke execute on function erp.lock_category_tree_write(),erp.assert_category_depth(),erp.validate_category_depth_write() from public,anon,authenticated;
notify pgrst,'reload schema';
