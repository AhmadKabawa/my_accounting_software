-- Rollback-only verification for currencies.created_at after migration 12.
-- Run on an isolated test project; this script performs no persistent writes.
begin;

do $test$
declare
  v_is_not_null boolean;
  v_default text;
begin
  select (is_nullable = 'NO'), column_default
    into v_is_not_null, v_default
    from information_schema.columns
   where table_schema = 'public'
     and table_name = 'currencies'
     and column_name = 'created_at';

  if not found then
    raise exception 'public.currencies.created_at is missing';
  end if;
  if v_is_not_null is distinct from true then
    raise exception 'currencies.created_at must be NOT NULL';
  end if;
  if v_default is null then
    raise exception 'currencies.created_at must have a default';
  end if;
end;
$test$;

rollback;
