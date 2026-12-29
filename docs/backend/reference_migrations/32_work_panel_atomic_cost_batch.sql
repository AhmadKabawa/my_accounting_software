-- B1: one atomic request delegates every valuation/journal to canonical set_variant_cost.
-- B3 prerequisite: group append-only rows at insertion; do not rewrite historical events.
begin;
alter table public.cost_adjustments add column if not exists batch_id uuid;
alter table public.cost_adjustments add column if not exists scope_json jsonb;
alter table public.variant_prices add column if not exists batch_id uuid;
alter table public.variant_prices add column if not exists scope_json jsonb;
alter table public.stock_movements add column if not exists batch_id uuid;
alter table public.stock_movements add column if not exists scope_json jsonb;
create index if not exists ix_cost_adjustments_batch_id on public.cost_adjustments(batch_id) where batch_id is not null;

create or replace function erp.work_panel_cost_batch_metadata()
returns trigger language plpgsql security invoker set search_path to '' as $$
begin
  if current_setting('erp.work_panel_batch_id',true) <> '' then
    new.batch_id := nullif(current_setting('erp.work_panel_batch_id',true),'')::uuid;
    new.scope_json := nullif(current_setting('erp.work_panel_scope',true),'')::jsonb;
  end if;
  return new;
end $$;
revoke all on function erp.work_panel_cost_batch_metadata() from public,anon,authenticated;
drop trigger if exists trg_work_panel_cost_batch_metadata on public.cost_adjustments;
create trigger trg_work_panel_cost_batch_metadata before insert on public.cost_adjustments
for each row execute function erp.work_panel_cost_batch_metadata();

create or replace function public.set_variants_cost(p_variant_ids bigint[],p_cost numeric,p_currency bigint,p_reason text)
returns table(batch_id uuid,affected_count integer)
language plpgsql security definer set search_path to '' as $$
declare
  v_ids bigint[]; v_id bigint; v_product bigint; v_count integer; v_products integer;
  v_batch uuid := gen_random_uuid(); v_scope jsonb;
  v_old_batch text := coalesce(current_setting('erp.work_panel_batch_id',true),'');
  v_old_scope text := coalesce(current_setting('erp.work_panel_scope',true),'');
  v_period bigint; v_colors bigint[]; v_sizes bigint[];
begin
  if auth.uid() is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Login required'); end if;
  perform erp.require_perm(array['costs.manage']);
  if p_variant_ids is null or cardinality(p_variant_ids)=0 or cardinality(p_variant_ids)>500
     or array_position(p_variant_ids,null) is not null or p_cost is null or p_cost<0
     or p_reason is null or length(btrim(p_reason)) not between 1 and 500 then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid cost batch');
  end if;
  select array_agg(distinct id order by id) into v_ids from unnest(p_variant_ids) id;
  perform 1 from public.product_variants v where v.id=any(v_ids) order by v.id for update;
  select count(*),count(distinct v.product_id),min(v.product_id) into v_count,v_products,v_product
  from public.product_variants v where v.id=any(v_ids);
  if v_count<>cardinality(v_ids) or v_products<>1 or not exists(select 1 from public.currencies c where c.id=p_currency and c.is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid variant or currency in cost batch');
  end if;
  v_period := erp.period_for(current_date);
  if not exists(select 1 from public.fiscal_periods f where f.id=v_period and f.status='OPEN') then
    perform erp.raise_err('ERP08','PERIOD_CLOSED','Accounting period closed');
  end if;
  v_scope := jsonb_build_object('type','variants','variant_ids',to_jsonb(v_ids),'product_id',v_product);
  if v_count=(select count(*) from public.product_variants v where v.product_id=v_product) then
    v_scope := v_scope || jsonb_build_object('type','wholeProduct');
  elsif v_count=1 then
    v_scope := v_scope || jsonb_build_object('type','singleVariant');
  else
    select array_agg(distinct v.product_color_id),array_agg(distinct v.size_id)
      into v_colors,v_sizes from public.product_variants v where v.id=any(v_ids);
    if array_position(v_colors,null) is null and v_count=(select count(*) from public.product_variants v
        where v.product_id=v_product and v.product_color_id=any(v_colors)) then
      v_scope := v_scope || jsonb_build_object('type','byColors','color_ids',to_jsonb(v_colors));
    elsif array_position(v_sizes,null) is null and v_count=(select count(*) from public.product_variants v
        where v.product_id=v_product and v.size_id=any(v_sizes)) then
      v_scope := v_scope || jsonb_build_object('type','bySizes','size_ids',to_jsonb(v_sizes));
    elsif array_position(v_colors,null) is null and array_position(v_sizes,null) is null and
      v_count=(select count(*) from public.product_variants v where v.product_id=v_product
        and v.product_color_id=any(v_colors) and v.size_id=any(v_sizes)) then
      v_scope := v_scope || jsonb_build_object('type','byColorSize','color_ids',to_jsonb(v_colors),'size_ids',to_jsonb(v_sizes));
    end if;
  end if;
  perform set_config('erp.work_panel_batch_id',v_batch::text,true);
  perform set_config('erp.work_panel_scope',v_scope::text,true);
  foreach v_id in array v_ids loop
    perform public.set_variant_cost(v_id,p_cost,p_currency,btrim(p_reason));
  end loop;
  perform set_config('erp.work_panel_batch_id',v_old_batch,true);
  perform set_config('erp.work_panel_scope',v_old_scope,true);
  return query select v_batch,v_count;
end $$;
revoke all on function public.set_variants_cost(bigint[],numeric,bigint,text) from public,anon;
grant execute on function public.set_variants_cost(bigint[],numeric,bigint,text) to authenticated;
notify pgrst,'reload schema';
commit;
