begin;
create or replace function public.get_cost_adjustment_batch_count(p_product bigint default null,
  p_from timestamptz default null,p_to timestamptz default null)
returns table(total_count bigint) language sql stable security definer set search_path to '' as $$
  with visible as (
    select a.*,case when a.target_type='PRODUCT' then a.target_id else v.product_id end as pid
    from erp.visible_cost_adjustments() a
    left join public.product_variants v on a.target_type='VARIANT' and v.id=a.target_id
    where a.target_type in ('PRODUCT','VARIANT')
  )
  select count(*) from (
    select a.pid,coalesce(a.batch_id::text,'cost:'||a.id::text),max(a.created_at)
    from visible a where a.pid is not null and (p_product is null or a.pid=p_product)
    group by a.pid,coalesce(a.batch_id::text,'cost:'||a.id::text),a.batch_id
    having (p_from is null or max(a.created_at)>=p_from)
      and (p_to is null or max(a.created_at)<p_to)
  ) grouped;
$$;
revoke all on function public.get_cost_adjustment_batch_count(bigint,timestamptz,timestamptz) from public,anon;
grant execute on function public.get_cost_adjustment_batch_count(bigint,timestamptz,timestamptz) to authenticated;
notify pgrst,'reload schema';
commit;
