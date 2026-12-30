-- Remove only the two additive CAT-10 fields from v59 item projections.
-- Preserve unrelated changes to the functions and their grants.
begin;

do $migration$
declare
  patch record;
  definition text;
begin
  for patch in
    select address, amended as before_text, original as after_text
    from (values
        ('public.get_sales_history_document(bigint,boolean)'::regprocedure,
         $key$'id',x.id,'product',i.product,'sku',i.sku,$key$,
         $key$'id',x.id,'product_id',(select v.product_id from public.product_variants v where v.id=i.variant_id),
      'variant_id',i.variant_id,'product',i.product,'sku',i.sku,$key$),
        ('public.get_sales_history_document(bigint,boolean)'::regprocedure,
         $key$'id',i.id,'product',i.product,'sku',i.sku,$key$,
         $key$'id',i.id,'product_id',(select v.product_id from public.product_variants v where v.id=i.variant_id),
      'variant_id',i.variant_id,'product',i.product,'sku',i.sku,$key$),
        ('public.get_sale_return_context(bigint)'::regprocedure,
         $key$'id',i.id,'product',i.product,'sku',i.sku,$key$,
         $key$'id',i.id,'product_id',(select v.product_id from public.product_variants v where v.id=i.variant_id),
      'variant_id',i.variant_id,'product',i.product,'sku',i.sku,$key$)
    ) patches(address, original, amended)
  loop
    definition := pg_get_functiondef(patch.address);
    if strpos(definition, patch.after_text) > 0
      and strpos(definition, patch.before_text) = 0 then
      continue;
    end if;
    if length(definition) - length(replace(definition, patch.before_text, ''))
      <> length(patch.before_text) or strpos(definition, patch.after_text) > 0 then
      raise exception 'Unexpected sales item projection in %', patch.address;
    end if;
    execute replace(definition, patch.before_text, patch.after_text);
  end loop;
end
$migration$;

commit;
