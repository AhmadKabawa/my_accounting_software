-- B2 forward-only; no data backfill, no schema change.
-- The live set_model_cost delegates to set_variant_cost, as does set_variants_cost.
begin;
do $patch$
declare source text; patched text; model_source text; batch_source text;
begin
  source := pg_get_functiondef('public.set_variant_cost(bigint,numeric,bigint,text)'::regprocedure);
  model_source := pg_get_functiondef('public.set_model_cost(bigint,numeric,bigint,text)'::regprocedure);
  batch_source := pg_get_functiondef('public.set_variants_cost(bigint[],numeric,bigint,text)'::regprocedure);
  if strpos(source,'(variant_id, currency_id, average_cost, last_purchase_cost)')=0
     or strpos(source,'values (p_variant, erp.base_currency_id(), v_new, v_new)')=0
     or strpos(source,','||chr(10)||'         last_purchase_cost = excluded.last_purchase_cost')=0
     or strpos(model_source,'public.set_variant_cost(')=0
     or strpos(batch_source,'public.set_variant_cost(')=0 then
    raise exception 'B2 source drift — inspect the deployed writers';
  end if;
  patched := replace(source,'(variant_id, currency_id, average_cost, last_purchase_cost)',
    '(variant_id, currency_id, average_cost)');
  patched := replace(patched,'values (p_variant, erp.base_currency_id(), v_new, v_new)',
    'values (p_variant, erp.base_currency_id(), v_new)');
  patched := replace(patched,','||chr(10)||'         last_purchase_cost = excluded.last_purchase_cost','');
  if patched ilike '%last_purchase_cost%' then raise exception 'B2 incomplete patch'; end if;
  execute patched;
end $patch$;
notify pgrst,'reload schema';
commit;
