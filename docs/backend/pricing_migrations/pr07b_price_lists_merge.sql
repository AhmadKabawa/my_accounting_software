alter table public.price_lists add column merged_into_id bigint references public.price_lists(id);
create index ix_price_lists_merged_into_id on public.price_lists(merged_into_id);
comment on column public.price_lists.merged_into_id is 'قائمة أُدمجت في القائمة المشار إليها. أسعارها سجل تاريخي ولا تُستعمل.';
comment on column public.price_lists.currency_id is 'عملة العرض الافتراضية للقائمة، وليست عملة الحساب';

create or replace function erp.guard_price_list_update() returns trigger
language plpgsql set search_path to 'public','pg_temp' as $f$
begin
  if tg_op = 'INSERT' then
    if new.is_default is true and new.is_active is false then
      raise exception 'An inactive price list cannot be inserted as the default'
        using errcode = '23514', constraint = 'price_list_default_must_be_active';
    end if;
    return new;
  end if;
  if new.is_default is true and new.is_active is false then
    raise exception 'An inactive price list cannot be the default'
      using errcode = '23514', constraint = 'price_list_default_must_be_active';
  end if;
  -- currency_id = عملة عرض فقط، يجوز تغييرها إلى عملة فعّالة
  if new.currency_id is distinct from old.currency_id
     and not exists (select 1 from public.currencies where id = new.currency_id and is_active) then
    raise exception 'Price list display currency must be active'
      using errcode = '23514', constraint = 'price_list_display_currency_active';
  end if;
  if old.is_default is true and new.is_active is false then
    raise exception 'The default price list cannot be deactivated'
      using errcode = '23514', constraint = 'price_list_default_must_be_active';
  end if;
  return new;
end $f$;

do $m$
declare r_old bigint; r_new bigint; w_old bigint; w_new bigint; syp bigint; k4 bigint; k5 bigint; kt bigint;
begin
  select id into strict r_old from public.price_lists where code='RETAIL-SYP';
  select id into strict r_new from public.price_lists where code='RETAIL-USD';
  select id into strict w_old from public.price_lists where code='WHOLESALE-SYP';
  select id into strict w_new from public.price_lists where code='WHOLESALE-USD';
  select id into strict syp from public.currencies where code='SYP' and is_active;

  update public.price_lists set is_default=false where is_default;
  update public.price_lists set is_default=true where id=r_new;

  update public.customers set default_price_list_id = case default_price_list_id when r_old then r_new else w_new end
   where default_price_list_id in (r_old,w_old);
  update public.pos_terminal_price_lists set price_list_id = case price_list_id when r_old then r_new else w_new end
   where price_list_id in (r_old,w_old);
  update public.user_price_lists set price_list_id = case price_list_id when r_old then r_new else w_new end
   where price_list_id in (r_old,w_old);
  update public.sales set price_list_id = case price_list_id when r_old then r_new else w_new end
   where price_list_id in (r_old,w_old) and doc_status='DRAFT';

  -- أسطر القاعدة التجريبية: السطران السوريان مطابقان للدولاريين
  select id into strict kt from public.price_rules where code='TEST-CAP-MU20';
  delete from public.price_rule_lines a using public.price_rule_lines b
   where a.rule_id=kt and b.rule_id=kt
     and ((a.price_list_id=r_old and b.price_list_id=r_new) or (a.price_list_id=w_old and b.price_list_id=w_new))
     and (a.calculation_method,a.percentage,a.cost_basis,a.rounding_increment,a.is_active)
         is not distinct from (b.calculation_method,b.percentage,b.cost_basis,b.rounding_increment,b.is_active);

  -- دمج القاعدة 12 في ج: كلتاهما مفرق، فسطر 12 مطابق لسطر ج بعد الدمج
  select id into strict k4 from public.price_rules where code='ج';
  select id into strict k5 from public.price_rules where code='12';
  if not exists (
    select 1 from public.price_rule_lines a join public.price_rule_lines b
      on a.rule_id=k4 and b.rule_id=k5 and a.price_list_id=r_new and b.price_list_id=r_old
     and (a.calculation_method,a.percentage,a.cost_basis,a.rounding_increment,a.is_active)
         is not distinct from (b.calculation_method,b.percentage,b.cost_basis,b.rounding_increment,b.is_active))
     or (select count(*) from public.price_rule_lines where rule_id=k5) <> 1
     or exists (select target_type,target_id from public.price_rule_targets where rule_id=k5
                except select target_type,target_id from public.price_rule_targets where rule_id=k4) then
    raise exception 'rules 4/5 are no longer identical';
  end if;
  delete from public.price_rules where id=k5;
  update public.price_rules set notes = concat_ws(E'\n', notes, 'دُمجت فيها القاعدة 12 في pr07b') where id=k4;

  if exists (select 1 from public.price_rule_lines where price_list_id in (r_old,w_old)) then
    raise exception 'unmerged rule lines remain';
  end if;

  update public.price_lists set code='RETAIL', name='RETAIL', currency_id=syp where id=r_new;
  update public.price_lists set code='WHOLESALE', name='WHOLESALE', currency_id=syp where id=w_new;
  update public.price_lists set is_active=false, merged_into_id=r_new where id=r_old;
  update public.price_lists set is_active=false, merged_into_id=w_new where id=w_old;
end $m$;

alter table public.variant_prices add constraint ex_variant_prices_no_overlap
  exclude using gist (variant_id with =, price_list_id with =, tstzrange(valid_from, valid_to) with &&);

create or replace function erp.resolve_price_core(p_variant bigint, p_price_list bigint, p_display_currency bigint default null, p_at timestamptz default now())
returns table(amount numeric, currency_id bigint, source text, price_source text, fixed_non_base boolean, original_currency_id bigint, original_amount numeric)
language plpgsql stable security definer set search_path to '' as $f$
declare
  v_list_cur bigint; v_target bigint; v_prod bigint; v_amt numeric; v_cur bigint; v_src text; v_cost numeric; v_w record;
  v_psrc text; v_orig_amt numeric; v_orig_cur bigint; v_fixed boolean := false; v_base bigint := erp.base_currency_id();
  v_inc numeric := null;
begin
  select pl.currency_id into v_list_cur from public.price_lists pl where pl.id = p_price_list;
  if v_list_cur is null then perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة'); end if;
  select v.product_id into v_prod from public.product_variants v where v.id = p_variant;
  v_target := coalesce(p_display_currency, v_list_cur);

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
        v_psrc := 'rule'; v_orig_cur := v_list_cur; v_orig_amt := null; v_inc := v_w.rounding_increment;
      end if;
    end if;
  end if;

  if v_amt is null then return; end if;

  if v_target <> v_cur then
    v_amt := v_amt * erp.resolve_rate(v_cur, null, p_at) / erp.resolve_rate(v_target, null, p_at);
    v_cur := v_target;
  end if;
  v_amt := erp.round_rule_price(v_amt, v_cur, v_list_cur, v_inc);

  return query select v_amt, v_cur, v_src, v_psrc, v_fixed, v_orig_cur, v_orig_amt;
end $f$;

-- manual_price: السعر اليدوي الساري محوّلاً إلى عملة عرض القائمة
do $m$
declare d text; n text;
begin
  d := pg_get_functiondef('public.get_product_pricing(bigint,bigint)'::regprocedure);
  d := replace(d, E'\r\n', E'\n');
  n := replace(d, 'mp.id as manual_price_id, mp.amount as manual_price,', 'mp.id as manual_price_id, mp.amount as manual_price, mp.currency_id as manual_currency_id,');
  n := replace(n, 'select vp.id, vp.amount, vp.valid_from', 'select vp.id, vp.amount, vp.valid_from, vp.currency_id');
  n := regexp_replace(n, '\s+and vp\.currency_id = v_list_currency', '');
  n := replace(n, 'manual_price := r.manual_price; manual_price_id', 'manual_price := r.manual_price;
    if r.manual_price is not null and r.manual_currency_id <> v_list_currency then
      begin
        manual_price := erp.round_currency(r.manual_price * erp.resolve_rate(r.manual_currency_id, null, v_now)
                        / erp.resolve_rate(v_list_currency, null, v_now), v_list_currency);
      exception when sqlstate ''ERP15'' then manual_price := null;
      end;
    end if;
    manual_price_id');
  if n = d or position('manual_currency_id <> v_list_currency' in n) = 0 or position('vp.currency_id = v_list_currency' in n) > 0 then
    raise exception 'get_product_pricing patch failed';
  end if;
  execute n;
end $m$;

create function public.get_product_pricing_detail(p_product_id bigint, p_price_list_id bigint)
returns table(variant_id bigint, sku text, effective_price numeric, effective_currency_id bigint, price_source text,
  manual_price numeric, manual_price_id bigint, original_amount numeric, original_currency_id bigint, entry_source text, fixed_non_base boolean)
language sql stable security definer set search_path to '' as $f$
  select p.variant_id, p.sku, p.effective_price, p.effective_currency_id, p.price_source, p.manual_price, p.manual_price_id,
         vp.amount, vp.currency_id, vp.price_source::text, coalesce(vp.currency_id <> erp.base_currency_id(), false)
    from public.get_product_pricing(p_product_id, p_price_list_id) p
    left join public.variant_prices vp on vp.id = p.manual_price_id
   order by p.variant_id;
$f$;
revoke all on function public.get_product_pricing_detail(bigint,bigint) from public, anon;
grant execute on function public.get_product_pricing_detail(bigint,bigint) to authenticated, service_role;

create or replace function public.set_model_price_detailed(p_product bigint, p_price_list bigint, p_amount numeric, p_currency bigint, p_valid_from timestamptz default now(), p_reason text default null, p_price_source text default 'manual')
returns table(updated_count integer, price_currency_id bigint, fixed_non_base boolean)
language plpgsql security definer set search_path to '' as $f$
declare n integer; v_list_cur bigint; v_cur bigint; v_merged bigint; v_from timestamptz := coalesce(p_valid_from, now());
begin
  perform erp.require_perm(array['pricing.manage']);
  if p_amount is null or p_amount < 0 then perform erp.raise_err('ERP22','INVALID_STATE','السعر غير صالح'); end if;
  if p_price_source is null or p_price_source not in ('manual','import') then perform erp.raise_err('ERP22','INVALID_STATE','مصدر السعر غير صالح'); end if;
  select pl.currency_id, pl.merged_into_id into v_list_cur, v_merged from public.price_lists pl where pl.id = p_price_list;
  if v_list_cur is null then perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة'); end if;
  if v_merged is not null then perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار مدمجة، استخدم القائمة البديلة', format('merged_into_id=%s', v_merged)); end if;
  v_cur := coalesce(p_currency, v_list_cur);
  if not exists (select 1 from public.currencies c where c.id = v_cur and c.is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','العملة غير موجودة أو غير فعالة');
  end if;
  if not exists (select 1 from public.product_variants where product_id = p_product) then
    perform erp.raise_err('ERP22','INVALID_STATE','الموديل غير موجود أو بلا متغيرات');
  end if;
  if exists (select 1 from public.variant_prices vp join public.product_variants v on v.id = vp.variant_id
              where v.product_id = p_product and vp.price_list_id = p_price_list and vp.valid_from = v_from) then
    perform erp.raise_err('ERP22','INVALID_STATE','يوجد سعر يبدأ في التاريخ نفسه');
  end if;

  update public.variant_prices vp set valid_to = v_from
   where vp.price_list_id = p_price_list
     and vp.variant_id in (select id from public.product_variants where product_id = p_product)
     and (vp.valid_from is null or vp.valid_from < v_from) and (vp.valid_to is null or vp.valid_to > v_from);

  insert into public.variant_prices (variant_id, price_list_id, currency_id, amount, valid_from, valid_to, price_source, created_by, reason)
  select v.id, p_price_list, v_cur, p_amount, v_from,
         (select min(f.valid_from) from public.variant_prices f
           where f.variant_id = v.id and f.price_list_id = p_price_list and f.valid_from > v_from),
         p_price_source, auth.uid(), p_reason
    from public.product_variants v where v.product_id = p_product;
  get diagnostics n = row_count;

  updated_count := n; price_currency_id := v_cur; fixed_non_base := (v_cur <> erp.base_currency_id());
  return next;
end $f$;