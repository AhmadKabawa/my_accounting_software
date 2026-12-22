begin;

-- The shared allow-list helper remains the authority for user/list assignments.
-- Check an explicit branch before passing it to the shared helper.
drop function public.get_product_print_data(bigint[], bigint[], bigint[], timestamptz);

create function public.get_product_print_data(
  p_variant_ids bigint[],
  p_price_list_ids bigint[] default null,
  p_currency_ids bigint[] default null,
  p_at timestamptz default now(),
  p_branch bigint default null
) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
begin
  if coalesce(cardinality(p_price_list_ids), 0) > 0
     and not coalesce(erp.has_permission('pricing.manage'), false) then
    if (p_branch is not null and not coalesce(erp.can_access_branch(p_branch), false))
       or exists (
         select 1
         from unnest(p_price_list_ids) as requested(id)
         where not exists (
           select 1 from erp.allowed_price_list_ids(p_branch, null) as allowed(id)
           where allowed.id = requested.id
         )
       ) then
      perform erp.raise_err('ERP16', 'PERMISSION_DENIED', 'Price list outside permitted scope');
    end if;
  end if;
  return erp.normalize_print_prices(erp.get_product_print_data_internal(
    p_variant_ids, p_price_list_ids, p_currency_ids, p_at
  ));
end;
$$;

revoke all on function public.get_product_print_data(bigint[], bigint[], bigint[], timestamptz, bigint)
  from public, anon;
grant execute on function public.get_product_print_data(bigint[], bigint[], bigint[], timestamptz, bigint)
  to authenticated, service_role;

notify pgrst, 'reload schema';
commit;
