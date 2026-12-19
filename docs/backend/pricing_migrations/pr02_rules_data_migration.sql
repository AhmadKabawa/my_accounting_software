-- pr02: رفع القواعد الحالية إلى بنية الرأس/الأسطر/الأهداف مع الحفاظ على السلوك
do $$
begin
  -- ضمان: لا قاعدة قديمة بأكثر من بُعد واحد (وإلا تتغير دلالة AND إلى OR)
  if exists (
    select 1 from public.price_rules r
     where not r.is_system
       and ((r.product_id is not null)::int + (r.category_id is not null)::int
          + (r.brand_id is not null)::int + (r.product_type_id is not null)::int) > 1) then
    raise exception 'توجد قاعدة قديمة بأكثر من بُعد نطاق؛ لا يمكن ترحيلها بلا تغيير دلالتها';
  end if;
end $$;

-- الحالة
update public.price_rules r
   set status = case when r.is_active then 'active' else 'disabled' end
 where not r.is_system;

-- الأسطر: القائمة الفارغة = سطر لكل قائمة موجودة، والمحددة = سطر لتلك القائمة
insert into public.price_rule_lines (rule_id, price_list_id, calculation_method, percentage, cost_basis, rounding_increment, is_active)
select r.id, pl.id, r.calculation_method, r.percentage, r.cost_basis, null, true
  from public.price_rules r
  join public.price_lists pl on (r.price_list_id is null or r.price_list_id = pl.id)
 where not r.is_system
   and r.calculation_method is not null and r.percentage is not null;

-- الأهداف من أبعاد النطاق غير الفارغة
insert into public.price_rule_targets (rule_id, target_type, target_id)
select r.id, 'product', r.product_id from public.price_rules r where r.product_id is not null and not r.is_system
union all
select r.id, 'category', r.category_id from public.price_rules r where r.category_id is not null and not r.is_system
union all
select r.id, 'brand', r.brand_id from public.price_rules r where r.brand_id is not null and not r.is_system
union all
select r.id, 'product_type', r.product_type_id from public.price_rules r where r.product_type_id is not null and not r.is_system;

-- القاعدة العامة الثابتة: هيكل فقط، بلا أسطر وبلا أهداف
insert into public.price_rules (code, name, status, is_system, is_forced, is_active, priority, notes)
values ('SYSTEM-GLOBAL', 'القاعدة العامة', 'active', true, false, true, 0,
        'قاعدة ثابتة لا تُحذف ولا تُعطَّل. أسطرها (النسبة لكل قائمة أسعار) يحددها المالك؛ قبل ذلك تُرجَع حالة NO_RULE للمنتجات غير المغطاة.');