-- Behavioral smoke for already-installed 112 and 113.
-- Approved test project only. Rows roll back; identity sequences can advance.
begin;
set local lock_timeout = '3s';
set local statement_timeout = '15s';

do $test$
declare
  fixture text := 'backend-closeout-' || replace(gen_random_uuid()::text, '-', '');
  parent_category bigint := null;
  color_id bigint;
  canonical text;
  generated_code text;
  stored_hex text;
  failure_detail text;
begin
  for depth in 1..6 loop
    insert into public.categories (name, slug, parent_id)
    values (fixture || '-' || depth, fixture || '-' || depth, parent_category)
    returning id into parent_category;
  end loop;

  begin
    insert into public.categories (name, slug, parent_id)
    values (fixture || '-7', fixture || '-7', parent_category);
    raise exception 'Expected rejection of a seventh category level';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics failure_detail = pg_exception_detail;
    if failure_detail is distinct from 'CATEGORY_MAX_DEPTH' then raise; end if;
  end;

  select candidate.hex into strict canonical
  from (
    select upper(lpad(to_hex(n), 6, '0')) as hex
    from generate_series(11240000, 11240031) n
  ) candidate
  where not exists (
    select 1 from public.colors c
    where erp.normalize_color_hex(c.hex_code) = candidate.hex
  )
  order by candidate.hex
  limit 1;

  insert into public.colors (name, hex_code, server_generated_code)
  values (fixture, lower(canonical), true)
  returning id, code, hex_code into color_id, generated_code, stored_hex;

  if stored_hex is distinct from '#' || canonical
     or generated_code is null or right(generated_code, 6) <> canonical then
    raise exception 'Color identity was not normalized and generated';
  end if;

  begin
    insert into public.colors (name, hex_code, server_generated_code)
    values (fixture || '-duplicate', '#' || lower(canonical), true);
    raise exception 'Expected rejection of a canonical color duplicate';
  exception when unique_violation then
    null;
  end;

  if not exists (
    select 1 from public.colors_with_hue v
    where v.id = color_id and v.hex_key = canonical and v.color_family is not null
  ) then
    raise exception 'Hue projection missing for the fixture';
  end if;
end $test$;

rollback;
select 'catalog behavioral smoke passed; fixture rows rolled back' as result;
