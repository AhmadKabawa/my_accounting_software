-- Fix for 49: an explicit "price": null or "cost": null must behave like an omitted key.
-- Before this fix the whole save failed with ERP22. Test project only.
-- Applied to mgtkjmkaydqrugvhplci as 20261224025310 (after 49 = 20261224025238).
begin;
do $fix$
declare
  v_def text := pg_get_functiondef('public.save_product_with_variant_inheritance(bigint,timestamptz,jsonb,jsonb)'::regprocedure);
  v_old text;
  v_new text;
begin
  for v_old, v_new in select * from (values
    ($a$where plan ? 'price')$a$, $b$where nullif(plan->'price','null'::jsonb) is not null)$b$),
    ($a$where plan ? 'cost')$a$, $b$where nullif(plan->'cost','null'::jsonb) is not null)$b$),
    ($a$(values ('price', plan->'price'), ('cost', plan->'cost'))$a$,
     $b$(values ('price', nullif(plan->'price','null'::jsonb)), ('cost', nullif(plan->'cost','null'::jsonb)))$b$)
  ) t(o,n) loop
    if strpos(v_def, v_old) = 0 then raise exception 'expected text not found: %', v_old; end if;
    v_def := replace(v_def, v_old, v_new);
  end loop;
  execute v_def;
end $fix$;
notify pgrst,'reload schema';
commit;
