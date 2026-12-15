-- CAT-02: persist whether a variant name is generated or manually edited.
-- Existing rows are deliberately marked legacy because their provenance cannot
-- be reconstructed reliably. The trigger classifies future writes from the
-- canonical color/size/model name used by the CAT-02 generator.

alter table public.product_variants
  add column if not exists variant_name_source text;

update public.product_variants
   set variant_name_source = 'legacy'
 where variant_name_source is null;

alter table public.product_variants
  alter column variant_name_source set default 'generated',
  alter column variant_name_source set not null;

alter table public.product_variants
  drop constraint if exists product_variants_variant_name_source_check;

alter table public.product_variants
  add constraint product_variants_variant_name_source_check
  check (variant_name_source in ('generated', 'manual', 'legacy'));

create or replace function erp.sync_variant_name_source()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_color_name text;
  v_size_name text;
  v_model_code text;
  v_generated_name text;
begin
  select nullif(btrim(pc.name), ''),
         nullif(btrim(s.name), ''),
         nullif(btrim(p.model_code), '')
    into v_color_name, v_size_name, v_model_code
    from public.products p
    left join public.product_colors pc
      on pc.id = new.product_color_id
     and pc.product_id = new.product_id
    left join public.sizes s
      on s.id = new.size_id
   where p.id = new.product_id;

  v_generated_name := concat_ws(' / ', v_color_name, v_size_name);
  if nullif(v_generated_name, '') is null then
    v_generated_name := coalesce(v_model_code, 'Variant');
  end if;

  if nullif(btrim(new.variant_name), '') is null
     or btrim(new.variant_name) = v_generated_name then
    new.variant_name_source := 'generated';
  else
    new.variant_name_source := 'manual';
  end if;

  return new;
end;
$function$;

revoke all on function erp.sync_variant_name_source() from public, anon, authenticated, service_role;

drop trigger if exists trg_variant_name_source on public.product_variants;
create trigger trg_variant_name_source
before insert or update of variant_name, product_color_id, size_id
on public.product_variants
for each row
execute function erp.sync_variant_name_source();

comment on column public.product_variants.variant_name_source is
  'Name provenance: generated, manual, or legacy when historical origin cannot be inferred.';
