begin;

-- Keep the deployed data selection, currency conversion and input validation.
-- Restrict the original implementation to the RPC owner.
alter function public.get_product_print_data(bigint[], bigint[], bigint[], timestamptz)
  rename to get_product_print_data_internal;
alter function public.get_product_print_data_internal(bigint[], bigint[], bigint[], timestamptz)
  set schema erp;
revoke all on function erp.get_product_print_data_internal(bigint[], bigint[], bigint[], timestamptz)
  from public, anon, authenticated, service_role;

create function erp.normalize_print_prices(p_document jsonb)
returns jsonb
language plpgsql immutable set search_path = ''
as $$
declare
  item_row record;
  price_row record;
  value_row record;
  price_path text[];
  value_path text[];
  has_ok_value boolean;
  has_missing_value boolean;
  has_other_value boolean;
begin
  for item_row in
    select value, ordinality - 1 as idx
    from jsonb_array_elements(coalesce(nullif(p_document -> 'items', 'null'), '[]')) with ordinality
  loop
    for price_row in
      select value, ordinality - 1 as idx
      from jsonb_array_elements(coalesce(nullif(item_row.value -> 'prices', 'null'), '[]')) with ordinality
    loop
      if price_row.value ->> 'status' is distinct from 'ok' then
        continue;
      end if;
      price_path := array['items', item_row.idx::text, 'prices', price_row.idx::text];
      has_ok_value := false;
      has_missing_value := false;
      has_other_value := false;
      for value_row in
        select value, ordinality - 1 as idx
        from jsonb_array_elements(coalesce(nullif(price_row.value -> 'values', 'null'), '[]')) with ordinality
      loop
        if coalesce(value_row.value ->> 'status', 'ok') = 'ok' then
          if nullif(btrim(value_row.value ->> 'amount'), '') is null then
            value_path := price_path || array['values', value_row.idx::text, 'status'];
            p_document := jsonb_set(p_document, value_path, '"missing"');
            has_missing_value := true;
          else
            has_ok_value := true;
          end if;
        else
          has_other_value := true;
        end if;
      end loop;
      if has_missing_value and not (has_ok_value or has_other_value) then
        p_document := jsonb_set(p_document, price_path || array['status'], '"missing"');
      end if;
    end loop;
  end loop;
  return p_document;
end;
$$;

revoke all on function erp.normalize_print_prices(jsonb)
  from public, anon, authenticated, service_role;

create function public.get_product_print_data(
  p_variant_ids bigint[],
  p_price_list_ids bigint[] default null,
  p_currency_ids bigint[] default null,
  p_at timestamptz default now()
) returns jsonb
language sql stable security definer set search_path = ''
as $$
  select erp.normalize_print_prices(erp.get_product_print_data_internal($1, $2, $3, $4));
$$;

revoke all on function public.get_product_print_data(bigint[], bigint[], bigint[], timestamptz)
  from public, anon;
grant execute on function public.get_product_print_data(bigint[], bigint[], bigint[], timestamptz)
  to authenticated, service_role;

notify pgrst, 'reload schema';
commit;
