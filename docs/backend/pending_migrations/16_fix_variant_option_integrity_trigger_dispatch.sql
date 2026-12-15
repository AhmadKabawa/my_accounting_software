-- Correct the shared deferred trigger dispatcher: product_variants uses id,
-- while variant_option_values uses variant_id.
create or replace function erp.trg_assert_variant_option_integrity()
returns trigger
language plpgsql
security invoker
set search_path to ''
as $function$
begin
  if tg_table_name = 'product_variants' then
    if tg_op = 'DELETE' then
      perform erp.assert_variant_option_integrity(old.id);
      return null;
    end if;

    perform erp.assert_variant_option_integrity(new.id);

    if tg_op = 'UPDATE' and old.id is distinct from new.id then
      perform erp.assert_variant_option_integrity(old.id);
    end if;

    return null;
  end if;

  if tg_op = 'DELETE' then
    perform erp.assert_variant_option_integrity(old.variant_id);
    return null;
  end if;

  perform erp.assert_variant_option_integrity(new.variant_id);

  if tg_op = 'UPDATE' and old.variant_id is distinct from new.variant_id then
    perform erp.assert_variant_option_integrity(old.variant_id);
  end if;

  return null;
end;
$function$;
