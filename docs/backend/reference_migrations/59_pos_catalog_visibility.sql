-- POS 59: expose active category choices even when they have no published products.
-- Preserve the exact RPC signature, role checks and grant; no data changes.
begin;
create or replace function public.pos_catalog_categories(p_terminal bigint)
returns table(category_id bigint,name text,product_count bigint,sold_30d text)
language plpgsql stable security definer set search_path to ''
as $$
declare t public.pos_terminals;
begin
  t:=erp.pos_catalog_terminal58(p_terminal);
  return query with eligible as (
    select p.id from public.products p where p.status='published'
      and exists(select 1 from public.product_variants v where v.product_id=p.id and v.is_active)
  ), sold as (
    select v.product_id,sum(si.quantity) quantity from public.sales s
    join public.sale_items si on si.sale_id=s.id join public.product_variants v on v.id=si.variant_id
    where s.branch_id=t.branch_id and s.doc_status='POSTED' and s.sale_date>=now()-interval '30 days'
    group by v.product_id
  ), totals as (
    select c.id,c.name,count(distinct e.id) product_count,coalesce(sum(s.quantity),0) sold
    from public.categories c left join public.product_categories pc on pc.category_id=c.id
    left join eligible e on e.id=pc.product_id left join sold s on s.product_id=e.id
    where c.is_active group by c.id,c.name
  )
  select x.id,x.name::text,x.product_count,x.sold::text from totals x
  order by x.sold desc,x.name,x.id;
end $$;
notify pgrst, 'reload schema';
commit;
