-- pr06: مصدر سعر المتغير + عملة صريحة + resolve_price_detail
create extension if not exists btree_gist with schema extensions;

alter table public.variant_prices
  add column price_source varchar(20) not null default 'manual',
  add column created_by uuid references public.users(id) on delete set null,
  add column reason text;
alter table public.variant_prices add constraint ck_variant_prices_source check (price_source in ('manual','import'));
create index ix_variant_prices_created_by on public.variant_prices (created_by);

-- ===== نواة الحل: مصدر واحد لـ resolve_price وresolve_price_detail =====
create or replace function erp.resolve_price_core(p_variant bigint, p_price_list bigint, p_display_currency bigint default null, p_at timestamptz default now())
returns table(amount numeric, currency_id bigint, source text, price_source text, fixed_non_base boolean,
              original_currency_id bigint, original_amount numeric)
language plpgsql stable security definer set search_path to '' as $$
declare
  v_list_cur bigint; v_prod bigint; v_amt numeric; v_cur bigint; v_src text; v_cost numeric; v_w record;
  v_psrc text; v_orig_amt numeric; v_orig_cur bigint; v_fixed boolean := false; v_base bigint := erp.base_currency_id();
begin
  select pl.currency_id into v_list_cur from public.price_lists pl where pl.id = p_price_list;
  if v_list_cur is null then perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة'); end if;
  select v.product_id into v_prod from public.product_variants v where v.id = p_variant;

  select vp.amount, vp.currency_id, vp.price_source into v_amt, v_cur, v_psrc
    from public.variant_prices vp
   where vp.variant_id = p_variant and vp.price_list_id = p_price_list
     and (vp.valid_from is null or vp.valid_from <= p_at) and (vp.valid_to is null or vp.valid_to > p_at)
   order by vp.valid_from desc nulls last, vp.id desc limit 1;

  if v_amt is not null then
    v_src := 'VARIANT_PRICE'; v_orig_amt := v_amt; v_orig_cur := v_cur; v_fixed := (v_cur <> v_base);
  else
    select * into v_w from erp.pick_price_rule(v_prod, p_price_list, p_at);
    if found then
      v_cost := erp.resolve_cost_basis(p_variant, p_at, v_w.cost_basis);
      if v_cost is not null then
        v_amt := erp.rule_base_price(v_cost, v_w.calculation_method, v_w.percentage) / erp.resolve_rate(v_list_cur, null, p_at);
        v_cur := v_list_cur; v_src := 'RULE:' || v_w.rule_id || ':' || v_w.calculation_method;
        v_psrc := 'rule'; v_orig_cur := v_list_cur; v_orig_amt := null;
      end if;
    end if;
  end if;

  if v_amt is null then return; end if;

  if p_display_currency is not null and p_display_currency <> v_cur then
    v_amt := v_amt * erp.resolve_rate(v_cur, null, p_at) / erp.resolve_rate(p_display_currency, null, p_at);
    v_cur := p_display_currency;
  end if;
  v_amt := erp.round_rule_price(v_amt, v_cur, v_list_cur, case when v_src like 'RULE:%' then v_w.rounding_increment end);

  return query select v_amt, v_cur, v_src, v_psrc, v_fixed, v_orig_cur, v_orig_amt;
end $$;
revoke execute on function erp.resolve_price_core(bigint,bigint,bigint,timestamptz) from public, anon, authenticated;

create or replace function public.resolve_price(p_variant bigint, p_price_list bigint, p_display_currency bigint default null, p_at timestamptz default now())
returns table(amount numeric, currency_id bigint, source text)
language plpgsql stable security definer set search_path to '' as $$
begin
  return query
  select r.amount, r.currency_id,
         case when r.source like 'RULE:%' and not erp.has_any_permission(array['pricing.manage','costs.view']) then 'RULE' else r.source end
    from erp.resolve_price_core(p_variant, p_price_list, p_display_currency, p_at) r;
end $$;

create or replace function public.resolve_price_detail(p_variant bigint, p_price_list bigint, p_display_currency bigint default null, p_at timestamptz default now())
returns table(amount numeric, currency_id bigint, source text, price_source text, fixed_non_base boolean,
              original_currency_id bigint, original_amount numeric)
language plpgsql stable security definer set search_path to '' as $$
begin
  return query
  select r.amount, r.currency_id,
         case when r.source like 'RULE:%' and not erp.has_any_permission(array['pricing.manage','costs.view']) then 'RULE' else r.source end,
         r.price_source, r.fixed_non_base, r.original_currency_id, r.original_amount
    from erp.resolve_price_core(p_variant, p_price_list, p_display_currency, p_at) r;
end $$;
revoke execute on function public.resolve_price_detail(bigint,bigint,bigint,timestamptz) from public, anon;
grant execute on function public.resolve_price_detail(bigint,bigint,bigint,timestamptz) to authenticated, service_role;

-- ===== set_variants_price: التوقيع القديم يبقى غلافاً، والجديد يقبل العملة =====
create or replace function public.set_variants_price(
  p_variant_ids bigint[], p_price_list_id bigint, p_amount numeric, p_currency_id bigint,
  p_reason text default null, p_price_source text default 'manual')
returns table(updated_count integer, deleted_future_count integer, price_currency_id bigint, fixed_non_base boolean)
language plpgsql security definer set search_path to '' as $$
declare
  v_list_cur bigint; v_cur bigint; v_now timestamptz := now(); v_updated integer := 0; v_deleted integer := 0;
  v_requested integer; v_found integer;
begin
  perform erp.require_perm(array['pricing.manage']);
  if p_amount is null or p_amount <= 0 then perform erp.raise_err('ERP22','INVALID_STATE','السعر يجب أن يكون أكبر من صفر'); end if;
  if p_variant_ids is null or cardinality(p_variant_ids) = 0 then perform erp.raise_err('ERP22','INVALID_STATE','يجب تحديد متغير واحد على الأقل'); end if;
  if array_position(p_variant_ids, null) is not null then perform erp.raise_err('ERP22','INVALID_STATE','قائمة المتغيرات تحتوي على قيمة فارغة'); end if;
  if p_price_source is null or p_price_source not in ('manual','import') then perform erp.raise_err('ERP22','INVALID_STATE','مصدر السعر غير صالح'); end if;

  select pl.currency_id into v_list_cur from public.price_lists pl where pl.id = p_price_list_id and pl.is_active for update;
  if v_list_cur is null then perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة أو غير فعالة'); end if;
  v_cur := coalesce(p_currency_id, v_list_cur);
  if not exists (select 1 from public.currencies c where c.id = v_cur and c.is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','العملة غير موجودة أو غير فعالة');
  end if;

  select count(distinct x), count(distinct v.id) into v_requested, v_found
    from unnest(p_variant_ids) x left join public.product_variants v on v.id = x;
  if v_requested = 0 or v_found <> v_requested then perform erp.raise_err('ERP22','INVALID_STATE','يوجد متغير غير موجود ضمن التحديد'); end if;

  perform 1 from public.product_variants v where v.id = any(p_variant_ids) order by v.id for update;

  delete from public.variant_prices vp where vp.price_list_id = p_price_list_id and vp.variant_id = any(p_variant_ids) and vp.valid_from > v_now;
  get diagnostics v_deleted = row_count;

  update public.variant_prices vp set valid_to = v_now
   where vp.price_list_id = p_price_list_id and vp.variant_id = any(p_variant_ids)
     and (vp.valid_from is null or vp.valid_from <= v_now) and (vp.valid_to is null or vp.valid_to > v_now);

  insert into public.variant_prices (variant_id, price_list_id, currency_id, amount, valid_from, price_source, created_by, reason)
  select distinct v.id, p_price_list_id, v_cur, p_amount, v_now, p_price_source, auth.uid(), p_reason
    from public.product_variants v where v.id = any(p_variant_ids);
  get diagnostics v_updated = row_count;

  updated_count := v_updated; deleted_future_count := v_deleted;
  price_currency_id := v_cur; fixed_non_base := (v_cur <> erp.base_currency_id());
  return next;
end $$;

create or replace function public.set_variants_price(p_variant_ids bigint[], p_price_list_id bigint, p_amount numeric)
returns table(updated_count integer, deleted_future_count integer)
language plpgsql security definer set search_path to '' as $$
begin
  return query select s.updated_count, s.deleted_future_count
    from public.set_variants_price(p_variant_ids, p_price_list_id, p_amount, null::bigint, null::text, 'manual'::text) s;
end $$;

-- ===== set_model_price: العملة اختيارية (null = عملة القائمة) =====
create or replace function public.set_model_price_detailed(
  p_product bigint, p_price_list bigint, p_amount numeric, p_currency bigint,
  p_valid_from timestamptz default now(), p_reason text default null, p_price_source text default 'manual')
returns table(updated_count integer, price_currency_id bigint, fixed_non_base boolean)
language plpgsql security definer set search_path to '' as $$
declare n integer; v_list_cur bigint; v_cur bigint; v_from timestamptz := coalesce(p_valid_from, now());
begin
  perform erp.require_perm(array['pricing.manage']);
  if p_amount is null or p_amount < 0 then perform erp.raise_err('ERP22','INVALID_STATE','السعر غير صالح'); end if;
  if p_price_source is null or p_price_source not in ('manual','import') then perform erp.raise_err('ERP22','INVALID_STATE','مصدر السعر غير صالح'); end if;
  select pl.currency_id into v_list_cur from public.price_lists pl where pl.id = p_price_list;
  if v_list_cur is null then perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة'); end if;
  v_cur := coalesce(p_currency, v_list_cur);
  if not exists (select 1 from public.currencies c where c.id = v_cur and c.is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','العملة غير موجودة أو غير فعالة');
  end if;
  if not exists (select 1 from public.product_variants where product_id = p_product) then
    perform erp.raise_err('ERP22','INVALID_STATE','الموديل غير موجود أو بلا متغيرات');
  end if;

  update public.variant_prices vp set valid_to = v_from
   where vp.price_list_id = p_price_list
     and vp.variant_id in (select id from public.product_variants where product_id = p_product)
     and (vp.valid_from is null or vp.valid_from < v_from) and (vp.valid_to is null or vp.valid_to > v_from);

  insert into public.variant_prices (variant_id, price_list_id, currency_id, amount, valid_from, price_source, created_by, reason)
  select v.id, p_price_list, v_cur, p_amount, v_from, p_price_source, auth.uid(), p_reason
    from public.product_variants v where v.product_id = p_product;
  get diagnostics n = row_count;

  updated_count := n; price_currency_id := v_cur; fixed_non_base := (v_cur <> erp.base_currency_id());
  return next;
end $$;

create or replace function public.set_model_price(p_product bigint, p_price_list bigint, p_amount numeric, p_currency bigint, p_valid_from timestamptz default now())
returns integer language plpgsql security definer set search_path to '' as $$
declare n integer;
begin
  select d.updated_count into n from public.set_model_price_detailed(p_product, p_price_list, p_amount, p_currency, p_valid_from, null, 'manual') d;
  return n;
end $$;

revoke execute on function public.set_variants_price(bigint[],bigint,numeric,bigint,text,text),
  public.set_model_price_detailed(bigint,bigint,numeric,bigint,timestamptz,text,text) from public, anon;
grant execute on function public.set_variants_price(bigint[],bigint,numeric,bigint,text,text),
  public.set_model_price_detailed(bigint,bigint,numeric,bigint,timestamptz,text,text) to authenticated, service_role;

-- حارس عدم التراجع مرة أخرى
do $$
declare n int;
begin
  select count(*) into n from erp.pr_baseline_resolve b
    left join lateral public.resolve_price(b.variant_id, b.price_list_id, b.display_currency_id, now()) rp on true
   where (b.amount, b.currency_id, b.source) is distinct from (rp.amount, rp.currency_id, rp.source);
  if n > 0 then raise exception 'pr06 regression: % rows differ from baseline', n; end if;
end $$;