-- pr01: بنية القواعد الجديدة (رأس + أسطر + أهداف)

-- 1) أعمدة الرأس الجديدة
alter table public.price_rules
  add column status     varchar(20) not null default 'draft',
  add column valid_from timestamptz,
  add column valid_to   timestamptz,
  add column is_forced  boolean not null default false,
  add column is_system  boolean not null default false,
  add column notes      text;

alter table public.price_rules
  add constraint ck_price_rules_status check (status in ('draft','active','disabled')),
  add constraint ck_price_rules_valid_period check (valid_to is null or valid_from is null or valid_to > valid_from),
  add constraint ck_price_rules_system_scope check (
    not is_system or (product_id is null and category_id is null and brand_id is null
                      and product_type_id is null and price_list_id is null));

-- الأعمدة القديمة تبقى للتوافق لكنها لم تعد إلزامية (القواعد الجديدة لا تحملها في الرأس)
alter table public.price_rules
  alter column calculation_method drop not null,
  alter column percentage drop not null,
  alter column cost_basis drop not null;

create unique index ux_price_rules_one_system on public.price_rules (is_system) where is_system;

-- 2) أسطر القاعدة: سطر لكل قائمة أسعار
create table public.price_rule_lines (
  id bigint generated always as identity primary key,
  uuid uuid not null default gen_random_uuid(),
  origin_node_id bigint not null default 1 references public.sync_nodes(id),
  updated_at timestamptz not null default now(),
  rule_id bigint not null references public.price_rules(id) on delete cascade,
  price_list_id bigint not null references public.price_lists(id),
  calculation_method varchar(20),
  percentage numeric,
  cost_basis varchar(20) not null default 'last_purchase',
  rounding_increment numeric,
  is_active boolean not null default true,
  constraint ux_price_rule_lines_rule_list unique (rule_id, price_list_id),
  constraint ck_price_rule_lines_method check (calculation_method is null or calculation_method in ('markup','margin')),
  constraint ck_price_rule_lines_pct check (percentage is null or (percentage >= 0 and (calculation_method is distinct from 'margin' or percentage < 100))),
  constraint ck_price_rule_lines_complete check ((calculation_method is null) = (percentage is null)),
  constraint ck_price_rule_lines_basis check (cost_basis in ('last_purchase','average')),
  constraint ck_price_rule_lines_round check (rounding_increment is null or rounding_increment > 0)
);
create unique index ux_price_rule_lines_uuid on public.price_rule_lines (uuid);
create index ix_price_rule_lines_price_list_id on public.price_rule_lines (price_list_id);

-- 3) أهداف القاعدة
create table public.price_rule_targets (
  id bigint generated always as identity primary key,
  uuid uuid not null default gen_random_uuid(),
  origin_node_id bigint not null default 1 references public.sync_nodes(id),
  updated_at timestamptz not null default now(),
  rule_id bigint not null references public.price_rules(id) on delete cascade,
  target_type varchar(20) not null,
  target_id bigint not null,
  constraint ck_price_rule_targets_type check (target_type in ('product','category','tag','brand','product_type')),
  constraint ux_price_rule_targets unique (rule_id, target_type, target_id)
);
create unique index ux_price_rule_targets_uuid on public.price_rule_targets (uuid);
create index ix_price_rule_targets_target on public.price_rule_targets (target_type, target_id);

-- 4) مشغّلات عامة
create trigger trg_set_updated_at before update on public.price_rule_lines for each row execute function erp.set_updated_at();
create trigger trg_audit after insert or delete or update on public.price_rule_lines for each row execute function erp.audit_row();
create trigger trg_set_updated_at before update on public.price_rule_targets for each row execute function erp.set_updated_at();
create trigger trg_audit after insert or delete or update on public.price_rule_targets for each row execute function erp.audit_row();

-- 5) RLS والصلاحيات (نفس نمط price_rules)
alter table public.price_rule_lines enable row level security;
alter table public.price_rule_targets enable row level security;

create policy p_read   on public.price_rule_lines for select to authenticated using ((select erp.has_any_permission(array['pricing.manage','costs.view'])));
create policy p_insert on public.price_rule_lines for insert to authenticated with check ((select erp.has_any_permission(array['pricing.manage'])));
create policy p_update on public.price_rule_lines for update to authenticated using ((select erp.has_any_permission(array['pricing.manage']))) with check ((select erp.has_any_permission(array['pricing.manage'])));
create policy p_delete on public.price_rule_lines for delete to authenticated using ((select erp.has_any_permission(array['pricing.manage'])));

create policy p_read   on public.price_rule_targets for select to authenticated using ((select erp.has_any_permission(array['pricing.manage','costs.view'])));
create policy p_insert on public.price_rule_targets for insert to authenticated with check ((select erp.has_any_permission(array['pricing.manage'])));
create policy p_update on public.price_rule_targets for update to authenticated using ((select erp.has_any_permission(array['pricing.manage']))) with check ((select erp.has_any_permission(array['pricing.manage'])));
create policy p_delete on public.price_rule_targets for delete to authenticated using ((select erp.has_any_permission(array['pricing.manage'])));

revoke all on public.price_rule_lines, public.price_rule_targets from anon, public;
grant select, insert, update, delete on public.price_rule_lines, public.price_rule_targets to authenticated;

-- 6) حماية القاعدة الثابتة
create or replace function erp.trg_price_rules_system_guard() returns trigger
language plpgsql security definer set search_path to '' as $$
begin
  if tg_op = 'INSERT' then
    if new.is_system and auth.uid() is not null then
      perform erp.raise_err('ERP22','INVALID_STATE','لا يجوز إنشاء قاعدة ثابتة يدوياً');
    end if;
    return new;
  elsif tg_op = 'DELETE' then
    if old.is_system then
      perform erp.raise_err('ERP22','INVALID_STATE','القاعدة العامة الثابتة لا تُحذف');
    end if;
    return old;
  else
    if old.is_system then
      if new.is_system is distinct from old.is_system then
        perform erp.raise_err('ERP22','INVALID_STATE','لا يمكن تغيير صفة القاعدة الثابتة');
      end if;
      if new.status is distinct from 'active' then
        perform erp.raise_err('ERP22','INVALID_STATE','القاعدة العامة الثابتة لا تُعطَّل');
      end if;
    elsif new.is_system then
      perform erp.raise_err('ERP22','INVALID_STATE','لا يمكن تحويل قاعدة عادية إلى ثابتة');
    end if;
    return new;
  end if;
end $$;
create trigger trg_price_rules_system_guard before insert or update or delete on public.price_rules
  for each row execute function erp.trg_price_rules_system_guard();

-- 7) حماية الأهداف: لا أهداف للقاعدة الثابتة، والهدف يجب أن يكون موجوداً
create or replace function erp.trg_price_rule_targets_guard() returns trigger
language plpgsql security definer set search_path to '' as $$
declare v_sys boolean; v_ok boolean;
begin
  select pr.is_system into v_sys from public.price_rules pr where pr.id = new.rule_id;
  if coalesce(v_sys, false) then
    perform erp.raise_err('ERP22','INVALID_STATE','القاعدة العامة الثابتة لا تقبل أهدافاً');
  end if;
  v_ok := case new.target_type
    when 'product'      then exists (select 1 from public.products p where p.id = new.target_id)
    when 'category'     then exists (select 1 from public.categories c where c.id = new.target_id)
    when 'tag'          then exists (select 1 from public.tags t where t.id = new.target_id)
    when 'brand'        then exists (select 1 from public.brands b where b.id = new.target_id)
    when 'product_type' then exists (select 1 from public.product_types t where t.id = new.target_id)
    else false end;
  if not v_ok then
    perform erp.raise_err('ERP22','INVALID_STATE','هدف القاعدة غير موجود', format('target_type=%s;target_id=%s', new.target_type, new.target_id));
  end if;
  return new;
end $$;
create trigger trg_price_rule_targets_guard before insert or update on public.price_rule_targets
  for each row execute function erp.trg_price_rule_targets_guard();

-- 8) منع حذف سجل مشار إليه كهدف لقاعدة (على غرار trg_block_delete_discount_target_ref)
create or replace function erp.trg_block_delete_price_rule_target_ref() returns trigger
language plpgsql set search_path to '' as $$
declare v_type text := tg_argv[0];
begin
  if exists (select 1 from public.price_rule_targets t where t.target_type = v_type and t.target_id = old.id) then
    raise exception 'السجل مستخدم كهدف لقاعدة تسعير؛ أوقفه بدلاً من حذفه'
      using errcode = '23503', constraint = 'price_rule_targets_target_ref',
            schema = tg_table_schema, table = tg_table_name,
            detail = format('price_rule_targets target_type=%s target_id=%s', v_type, old.id);
  end if;
  return old;
end $$;
create trigger trg_guard_price_rule_target_ref before delete on public.products     for each row execute function erp.trg_block_delete_price_rule_target_ref('product');
create trigger trg_guard_price_rule_target_ref before delete on public.categories   for each row execute function erp.trg_block_delete_price_rule_target_ref('category');
create trigger trg_guard_price_rule_target_ref before delete on public.brands       for each row execute function erp.trg_block_delete_price_rule_target_ref('brand');
create trigger trg_guard_price_rule_target_ref before delete on public.product_types for each row execute function erp.trg_block_delete_price_rule_target_ref('product_type');
create trigger trg_guard_price_rule_target_ref before delete on public.tags         for each row execute function erp.trg_block_delete_price_rule_target_ref('tag');