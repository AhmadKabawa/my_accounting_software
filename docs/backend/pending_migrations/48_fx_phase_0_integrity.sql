do $preflight$
begin
  if md5(pg_get_functiondef('erp.get_rate(bigint,bigint,timestamp with time zone)'::regprocedure)) <> '659efd487c50e3b670c8397e3f23a614' then
    raise exception 'FX phase 0 preflight failed: live definition changed: erp.get_rate(bigint,bigint,timestamp with time zone)';
  end if;
  if md5(pg_get_functiondef('erp.resolve_rate(bigint,numeric,timestamp with time zone)'::regprocedure)) <> 'dd54ef2693030a78fd9e09cdb2c3372e' then
    raise exception 'FX phase 0 preflight failed: live definition changed: erp.resolve_rate(bigint,numeric,timestamp with time zone)';
  end if;
  if md5(pg_get_functiondef('erp.exchange_rate_guard()'::regprocedure)) <> '464db5555d79792f5d6d821827223956' then
    raise exception 'FX phase 0 preflight failed: live definition changed: erp.exchange_rate_guard()';
  end if;
  if md5(pg_get_functiondef('erp.sale_header_guard()'::regprocedure)) <> '486d613f56162bd9cfdd59c2fb758a62' then
    raise exception 'FX phase 0 preflight failed: live definition changed: erp.sale_header_guard()';
  end if;
  if md5(pg_get_functiondef('erp.sale_item_guard()'::regprocedure)) <> '78d61cc0dc36b47718165ce6e8d9191b' then
    raise exception 'FX phase 0 preflight failed: live definition changed: erp.sale_item_guard()';
  end if;
  if md5(pg_get_functiondef('erp.payment_line_guard()'::regprocedure)) <> '636996e8813ccc87ed5439e60748d9c9' then
    raise exception 'FX phase 0 preflight failed: live definition changed: erp.payment_line_guard()';
  end if;
  if md5(pg_get_functiondef('erp.payment_allocation_guard()'::regprocedure)) <> '97f35fc74ce1a9d7f467d61e3744b695' then
    raise exception 'FX phase 0 preflight failed: live definition changed: erp.payment_allocation_guard()';
  end if;
  if md5(pg_get_functiondef('erp.money_transfer_guard()'::regprocedure)) <> '76c2eb40c94c4ca58dc19227993e86e0' then
    raise exception 'FX phase 0 preflight failed: live definition changed: erp.money_transfer_guard()';
  end if;
  if md5(pg_get_functiondef('erp.post_payment_core(bigint)'::regprocedure)) <> '48a128e9dba02720303e3942bdbf9c95' then
    raise exception 'FX phase 0 preflight failed: live definition changed: erp.post_payment_core(bigint)';
  end if;
  if md5(pg_get_functiondef('public.save_purchase_invoice_draft(bigint,jsonb,jsonb)'::regprocedure)) <> 'e7171a8bfa73195717ae0ba4289b08ec' then
    raise exception 'FX phase 0 preflight failed: live definition changed: public.save_purchase_invoice_draft(bigint,jsonb,jsonb)';
  end if;
  if md5(pg_get_functiondef('public.post_purchase_invoice(bigint)'::regprocedure)) <> '68f23d88616901e0fceacbdbdc3b42a6' then
    raise exception 'FX phase 0 preflight failed: live definition changed: public.post_purchase_invoice(bigint)';
  end if;
  if md5(pg_get_functiondef('public.refresh_draft_line_prices(bigint,bigint[])'::regprocedure)) <> 'cab270eb37d8c6e70ce38a15723757e1' then
    raise exception 'FX phase 0 preflight failed: live definition changed: public.refresh_draft_line_prices(bigint,bigint[])';
  end if;
  if (select column_default from information_schema.columns where table_schema='public' and table_name='sales' and column_name='exchange_rate') is distinct from '1' then
    raise exception 'FX phase 0 preflight failed: sales.exchange_rate default changed';
  end if;
  if (select column_default from information_schema.columns where table_schema='public' and table_name='expenses' and column_name='exchange_rate') is distinct from '1' then
    raise exception 'FX phase 0 preflight failed: expenses.exchange_rate default changed';
  end if;
  if (select column_default from information_schema.columns where table_schema='public' and table_name='purchase_invoices' and column_name='exchange_rate') is distinct from '1' then
    raise exception 'FX phase 0 preflight failed: purchase_invoices.exchange_rate default changed';
  end if;
  if not exists (
    select 1 from pg_policies
    where schemaname='public' and tablename='exchange_rates'
      and policyname='p_insert' and with_check ilike '%fx.rate.manual%'
  ) or not exists (
    select 1 from pg_policies
    where schemaname='public' and tablename='exchange_rates'
      and policyname='p_update' and qual ilike '%fx.rate.manual%'
      and with_check ilike '%fx.rate.manual%'
  ) then
    raise exception 'FX phase 0 preflight failed: exchange_rates RLS does not permit fx.rate.manual insert/update';
  end if;
  if exists (select 1 from information_schema.columns where table_schema='public' and table_name='purchase_invoices' and column_name='exchange_rate_reason') then
    raise exception 'FX phase 0 preflight failed: purchase invoice FX metadata already exists';
  end if;
  if exists (select 1 from pg_trigger where tgname='trg_00_fx_rate_guard' and not tgisinternal) then
    raise exception 'FX phase 0 preflight failed: FX guard trigger name already exists';
  end if;
end
$preflight$;


alter table public.sales alter column exchange_rate drop default;
alter table public.expenses alter column exchange_rate drop default;
alter table public.purchase_invoices alter column exchange_rate drop default;

alter table public.purchase_invoices
  add column exchange_rate_reason text,
  add column exchange_rate_reference numeric,
  add column exchange_rate_reference_id bigint,
  add column exchange_rate_set_by uuid;

alter table public.purchase_invoices
  add constraint purchase_invoice_manual_fx_reference_fk
    foreign key (exchange_rate_reference_id) references public.exchange_rates(id),
  add constraint purchase_invoice_manual_fx_user_fk
    foreign key (exchange_rate_set_by) references public.users(id),
  add constraint purchase_invoice_manual_fx_metadata_ck
    check (
      (exchange_rate_reason is null
       and exchange_rate_reference is null
       and exchange_rate_reference_id is null
       and exchange_rate_set_by is null)
      or
      (nullif(btrim(exchange_rate_reason), '') is not null
       and exchange_rate_reference > 0
       and exchange_rate_reference_id is not null
       and exchange_rate_set_by is not null)
    );

comment on column public.purchase_invoices.exchange_rate_reason is
  'Required reason when fx.rate.manual overrides the approved purchase invoice rate.';
comment on column public.purchase_invoices.exchange_rate_reference is
  'Approved base-per-document-currency rate used to validate the saved manual override.';
comment on column public.purchase_invoices.exchange_rate_reference_id is
  'Approved exchange_rates row used as the manual override reference.';
comment on column public.purchase_invoices.exchange_rate_set_by is
  'Authenticated user who entered the approved manual override.';

insert into public.settings(scope_type, setting_key, value_text)
select 'GLOBAL', 'FX_MAX_DEVIATION_PERCENT', '2'
where not exists (
  select 1 from public.settings
  where scope_type='GLOBAL' and setting_key='FX_MAX_DEVIATION_PERCENT'
);
insert into public.settings(scope_type, setting_key, value_text)
select 'GLOBAL', 'FX_MAX_AGE_HOURS', '24'
where not exists (
  select 1 from public.settings
  where scope_type='GLOBAL' and setting_key='FX_MAX_AGE_HOURS'
);

create or replace function erp.fx_max_deviation_percent(
  p_branch bigint default null,
  p_user uuid default null
) returns numeric
language plpgsql stable security definer
set search_path to ''
as $function$
declare
  v_text text;
  v_value numeric;
begin
  v_text := nullif(btrim(erp.get_setting('FX_MAX_DEVIATION_PERCENT', p_branch, p_user)), '');
  if v_text is null then return 2; end if;
  begin
    v_value := v_text::numeric;
  exception when others then
    perform erp.raise_err('ERP22','INVALID_STATE','إعداد حد انحراف سعر الصرف غير صالح');
  end;
  if v_value < 0 or v_value > 100 then
    perform erp.raise_err('ERP22','INVALID_STATE','إعداد حد انحراف سعر الصرف يجب أن يكون بين 0 و100');
  end if;
  return v_value;
end
$function$;

create or replace function erp.fx_max_age_hours(
  p_branch bigint default null,
  p_user uuid default null
) returns numeric
language plpgsql stable security definer
set search_path to ''
as $function$
declare
  v_text text;
  v_value numeric;
begin
  v_text := nullif(btrim(erp.get_setting('FX_MAX_AGE_HOURS', p_branch, p_user)), '');
  if v_text is null then return 24; end if;
  begin
    v_value := v_text::numeric;
  exception when others then
    perform erp.raise_err('ERP22','INVALID_STATE','إعداد الحد الأقصى لعمر سعر الصرف غير صالح');
  end;
  if v_value <= 0 or v_value > 8760 then
    perform erp.raise_err('ERP22','INVALID_STATE','إعداد عمر سعر الصرف يجب أن يكون أكبر من صفر ولا يتجاوز سنة');
  end if;
  return v_value;
end
$function$;

create or replace function erp.get_rate(
  p_from bigint,
  p_to bigint,
  p_at timestamp with time zone default now()
) returns numeric
language sql stable security definer
set search_path to ''
as $function$
  select case when p_from = p_to then 1::numeric else (
    select case when e.from_currency_id = p_from then e.rate else 1 / e.rate end
    from public.exchange_rates e
    where e.is_approved and e.rate_date <= p_at
      and ((e.from_currency_id = p_from and e.to_currency_id = p_to)
        or (e.from_currency_id = p_to and e.to_currency_id = p_from))
    order by e.rate_date desc, e.id desc
    limit 1
  ) end;
$function$;

create or replace function erp.resolve_rate(
  p_currency bigint,
  p_given numeric default null,
  p_at timestamp with time zone default now()
) returns numeric
language plpgsql stable security definer
set search_path to ''
as $function$
declare
  v_base bigint := erp.base_currency_id();
  v_rate numeric;
begin
  if p_currency is null then
    perform erp.raise_err('ERP22','INVALID_STATE','العملة مطلوبة لحساب سعر الصرف');
  end if;

  if p_currency = v_base then
    if p_given is not null and round(p_given, 8) <> 1 then
      perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
        'العملة الأساسية يجب أن تستخدم سعر صرف يساوي 1');
    end if;
    return 1;
  end if;

  v_rate := erp.get_rate(p_currency, v_base, p_at);
  if v_rate is null then
    perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
      'لا يوجد سعر صرف معتمد لهذه العملة مقابل العملة الأساسية',
      format('currency_id=%s;at=%s', p_currency, p_at));
  end if;

  -- Flutter sends the legacy base-per-currency multiplier rounded to 8 places.
  -- Validate at that wire precision, then return the full approved database rate.
  if p_given is not null
     and (p_given <= 0 or round(p_given, 8) <> round(v_rate, 8)) then
    perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
      'سعر الصرف المرسل لا يطابق السعر المعتمد',
      format('currency_id=%s;expected_8=%s;given_8=%s',
        p_currency, round(v_rate,8), round(p_given,8)));
  end if;
  return v_rate;
end
$function$;

create or replace function erp.resolve_purchase_rate(
  p_currency bigint,
  p_given numeric,
  p_at timestamp with time zone,
  p_reason text,
  p_branch bigint default null,
  p_user uuid default null
) returns numeric
language plpgsql stable security definer
set search_path to ''
as $function$
declare
  v_expected numeric;
  v_limit numeric;
begin
  v_expected := erp.resolve_rate(p_currency, null, p_at);
  if p_given is null or round(p_given, 8) = round(v_expected, 8) then
    return v_expected;
  end if;

  if p_given <= 0 then
    perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','سعر الصرف اليدوي يجب أن يكون موجباً');
  end if;
  if not erp.has_any_permission(array['fx.rate.manual']) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED',
      'تعديل سعر الصرف يتطلب صلاحية fx.rate.manual','fx.rate.manual');
  end if;
  if nullif(btrim(p_reason), '') is null then
    perform erp.raise_err('ERP22','INVALID_STATE','سبب تعديل سعر الصرف اليدوي مطلوب');
  end if;

  v_limit := erp.fx_max_deviation_percent(p_branch, p_user);
  if abs(p_given - v_expected) * 100 / v_expected > v_limit then
    perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
      format('انحراف السعر اليدوي يتجاوز الحد المسموح (%s%%)', v_limit),
      format('expected=%s;given=%s;max_deviation_percent=%s',
        v_expected,p_given,v_limit));
  end if;
  return p_given;
end
$function$;

create or replace function erp.exchange_rate_guard()
returns trigger
language plpgsql
set search_path to ''
as $function$
begin
  if tg_op = 'DELETE' then
    perform erp.raise_err('ERP06','FX_RATE_IMMUTABLE',
      'أسعار الصرف لا تُحذف — أضف سعراً جديداً أو أوقف السعر (is_approved = false)');
  end if;

  if tg_op = 'INSERT' then
    if coalesce(new.source, 'manual') = 'manual' then
      if not erp.has_any_permission(array['fx.rate.manage','fx.rate.manual']) then
        perform erp.raise_err('ERP16','PERMISSION_DENIED',
          'إضافة سعر يدوي تتطلب صلاحية fx.rate.manual أو fx.rate.manage');
      end if;
    elsif not erp.has_any_permission(array['fx.rate.manage']) then
      perform erp.raise_err('ERP16','PERMISSION_DENIED',
        'إضافة مصدر سعر صرف غير يدوي تتطلب صلاحية fx.rate.manage');
    end if;

    if new.is_approved
       and not erp.has_any_permission(array['fx.rate.manage']) then
      perform erp.raise_err('ERP16','PERMISSION_DENIED',
        'اعتماد سعر الصرف يتطلب صلاحية fx.rate.manage');
    end if;
    return new;
  end if;

  if new.is_approved is distinct from old.is_approved
     and not erp.has_any_permission(array['fx.rate.manage']) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED',
      'اعتماد أو إيقاف اعتماد سعر الصرف يتطلب صلاحية fx.rate.manage');
  end if;

  if (to_jsonb(new) - array['is_approved','note','updated_at']) is distinct from
     (to_jsonb(old) - array['is_approved','note','updated_at']) then
    perform erp.raise_err('ERP06','FX_RATE_IMMUTABLE',
      'أسعار الصرف لا تُعدَّل — أضف سعراً جديداً');
  end if;
  return new;
end
$function$;

drop trigger if exists trg_fx_guard on public.exchange_rates;
create trigger trg_fx_guard
before insert or update or delete on public.exchange_rates
for each row execute function erp.exchange_rate_guard();

create or replace function erp.sale_header_guard()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_given numeric;
begin
  if not erp.sys_active()
     and (
       tg_op = 'INSERT'
       or new.currency_id is distinct from old.currency_id
       or new.sale_date is distinct from old.sale_date
       or new.exchange_rate is distinct from old.exchange_rate
     ) then
    v_given := new.exchange_rate;
    if tg_op = 'UPDATE'
       and new.exchange_rate is not distinct from old.exchange_rate
       and (new.currency_id is distinct from old.currency_id
         or new.sale_date is distinct from old.sale_date) then
      v_given := null;
    end if;
    new.exchange_rate := erp.resolve_rate(new.currency_id, v_given, new.sale_date);
  end if;

  if auth.uid() is not null and not erp.sys_active() then
    if (new.discount > 0 or new.discount_id is not null)
       and (tg_op = 'INSERT' or new.discount is distinct from old.discount or new.discount_id is distinct from old.discount_id)
       and not erp.has_any_permission(array['sales.discount']) then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية منح الخصم','sales.discount');
    end if;

    if new.pos_session_id is not null
       and (tg_op = 'INSERT' or new.pos_session_id is distinct from old.pos_session_id) then
      perform erp.assert_session_owner(new.pos_session_id, new.branch_id);
    end if;

    if tg_op = 'INSERT' and new.price_list_id is null and new.channel in ('POS','PHONE') then
      new.price_list_id := erp.default_price_list_id(new.branch_id, new.pos_terminal_id);
      if new.price_list_id is null then
        perform erp.raise_err('ERP23','PRICE_LIST_NOT_ALLOWED',
          'لا توجد قائمة أسعار مسموحة لك على هذه النقطة. اطلب من المدير ربطك بقائمة أسعار');
      end if;
    end if;

    if new.price_list_id is not null
       and (tg_op = 'INSERT' or new.price_list_id is distinct from old.price_list_id)
       and not exists (
         select 1 from erp.allowed_price_list_ids(new.branch_id, new.pos_terminal_id) a(id)
         where a.id = new.price_list_id
       ) then
      perform erp.raise_err('ERP23','PRICE_LIST_NOT_ALLOWED',
        'قائمة الأسعار المحددة غير مسموحة لك أو لنقطة البيع',
        format('price_list_id=%s', new.price_list_id));
    end if;
  end if;
  return new;
end
$function$;

create or replace function erp.sale_item_guard()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_cur bigint;
  v_branch bigint;
  v_pl bigint;
  v_sale_at timestamptz;
  v_sellable boolean;
  v_active boolean;
  v_wbranch bigint;
  v_res_amt numeric;
  v_cap numeric;
  v_tol numeric;
  v_unit_tol numeric;
  v_price_rate numeric;
  v_expected_unit numeric;
begin
  select s.currency_id, s.branch_id, s.price_list_id, s.sale_date
    into v_cur, v_branch, v_pl, v_sale_at
  from public.sales s where s.id = new.sale_id;

  select w.is_sellable, w.is_active, w.branch_id
    into v_sellable, v_active, v_wbranch
  from public.warehouses w where w.id = new.warehouse_id;

  if not coalesce(v_sellable, false) or not coalesce(v_active, false) then
    perform erp.raise_err('ERP11','WAREHOUSE_NOT_SELLABLE',
      'المستودع غير قابل للبيع (تالف/مرتجعات/مركزي) أو غير فعّال',
      format('warehouse_id=%s', new.warehouse_id));
  end if;
  if v_wbranch is distinct from v_branch then
    perform erp.raise_err('ERP11','WAREHOUSE_NOT_SELLABLE',
      'لا يمكن البيع إلا من مستودع تابع لفرع الفاتورة',
      format('warehouse_id=%s;sale_branch=%s', new.warehouse_id, v_branch));
  end if;

  -- One server-owned multiplier from list-price currency to sale currency.
  if new.list_price_currency_id = v_cur then
    new.price_exchange_rate := null;
    v_expected_unit := new.list_price;
  else
    v_price_rate :=
      erp.resolve_rate(new.list_price_currency_id, null, v_sale_at)
      / erp.resolve_rate(v_cur, null, v_sale_at);

    if new.price_exchange_rate is not null
       and round(new.price_exchange_rate, 8) <> round(v_price_rate, 8) then
      perform erp.raise_err('ERP24','PRICE_MISMATCH',
        'سعر تحويل سعر القائمة لا يطابق السعر المعتمد',
        format('expected_rate=%s;given_rate=%s', v_price_rate, new.price_exchange_rate));
    end if;
    new.price_exchange_rate := v_price_rate;
    v_expected_unit := erp.round_currency(new.list_price * v_price_rate, v_cur);
  end if;

  v_unit_tol := erp.rounding_tolerance(v_cur);
  if abs(new.unit_price - v_expected_unit) > v_unit_tol then
    perform erp.raise_err('ERP24','PRICE_MISMATCH',
      'سعر الوحدة لا يطابق سعر القائمة بعد التحويل بالاتجاه المعتمد',
      format('expected_unit=%s;given_unit=%s;rate=%s',
        v_expected_unit, new.unit_price, coalesce(new.price_exchange_rate,1)));
  end if;

  if auth.uid() is not null and not erp.sys_active() then
    if (new.discount > 0 or new.discount_id is not null)
       and (tg_op = 'INSERT' or new.discount is distinct from old.discount or new.discount_id is distinct from old.discount_id)
       and not erp.has_any_permission(array['sales.discount']) then
      perform erp.raise_err('ERP16','PERMISSION_DENIED',
        'لا تملك صلاحية منح الخصم','sales.discount');
    end if;

    new.unit_cost := null;
    new.unit_cost_currency_id := null;

    if v_pl is not null
       and (tg_op = 'INSERT'
            or new.variant_id is distinct from old.variant_id
            or new.list_price is distinct from old.list_price
            or new.list_price_currency_id is distinct from old.list_price_currency_id
            or new.unit_price is distinct from old.unit_price
            or new.price_exchange_rate is distinct from old.price_exchange_rate) then
      select r.amount into v_res_amt
      from public.resolve_price(new.variant_id, v_pl, new.list_price_currency_id, v_sale_at) r;
      if v_res_amt is null then
        perform erp.raise_err('ERP25','PRICE_NOT_FOUND',
          'لا يوجد سعر لهذا الصنف في قائمة الأسعار المحددة، ولا يمكن بيعه قبل تحديد سعره',
          format('variant_id=%s;price_list_id=%s', new.variant_id, v_pl));
      end if;
      v_tol := erp.rounding_tolerance(new.list_price_currency_id);
      if abs(new.list_price - v_res_amt) > v_tol then
        perform erp.raise_err('ERP24','PRICE_MISMATCH',
          format('سعر السطر لا يطابق سعر القائمة (المعتمد %s). لا يجوز تعديل السعر، استخدم الخصم', trim_scale(v_res_amt)),
          format('variant_id=%s;expected=%s;given=%s', new.variant_id, v_res_amt, new.list_price));
      end if;
    end if;

    if new.discount > 0 and not erp.has_any_permission(array['discount.exceptional']) then
      v_cap := erp.discount_cap_percent(v_branch);
      if v_cap is not null
         and new.discount > round(v_cap / 100 * new.quantity * new.unit_price, 4) + erp.rounding_tolerance(v_cur) then
        perform erp.raise_err('ERP26','DISCOUNT_CAP_EXCEEDED',
          format('الخصم على السطر يتجاوز السقف المسموح (%s%% من قيمة السطر)', trim_scale(v_cap)),
          format('discount=%s;line_value=%s;cap_percent=%s',
            new.discount, new.quantity * new.unit_price, v_cap));
      end if;
    end if;
  end if;
  return new;
end
$function$;

create or replace function erp.expense_fx_guard()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_given numeric;
begin
  if new.reversal_of_id is not null then
    return new;
  end if;

  v_given := new.exchange_rate;
  if tg_op = 'UPDATE'
     and new.exchange_rate is not distinct from old.exchange_rate
     and (new.currency_id is distinct from old.currency_id
       or new.expense_date is distinct from old.expense_date) then
    v_given := null;
  end if;

  new.exchange_rate := erp.resolve_rate(new.currency_id, v_given, new.expense_date);
  return new;
end
$function$;

drop trigger if exists trg_00_fx_rate_guard on public.expenses;
create trigger trg_00_fx_rate_guard
before insert or update of currency_id, exchange_rate, expense_date, reversal_of_id
on public.expenses
for each row execute function erp.expense_fx_guard();

create or replace function erp.purchase_invoice_fx_guard()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_at timestamptz;
  v_expected numeric;
  v_reference_id bigint;
  v_manual_rate numeric;
  v_user uuid := auth.uid();
begin
  if new.doc_status <> 'DRAFT' or erp.sys_active() then
    return new;
  end if;

  if tg_op = 'UPDATE'
     and new.currency_id is not distinct from old.currency_id
     and new.invoice_date is not distinct from old.invoice_date
     and new.exchange_rate is not distinct from old.exchange_rate
     and new.exchange_rate_reason is not distinct from old.exchange_rate_reason then
    return new;
  end if;

  v_at := ((new.invoice_date + 1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE', new.branch_id, v_user), ''), 'UTC'))
    - interval '1 microsecond';

  v_expected := erp.resolve_rate(new.currency_id, null, v_at);
  v_manual_rate := erp.resolve_purchase_rate(
    new.currency_id, new.exchange_rate, v_at,
    new.exchange_rate_reason, new.branch_id, v_user
  );

  if round(v_manual_rate, 8) = round(v_expected, 8) then
    new.exchange_rate := v_expected;
    new.exchange_rate_reason := null;
    new.exchange_rate_reference := null;
    new.exchange_rate_reference_id := null;
    new.exchange_rate_set_by := null;
    return new;
  end if;

  select e.id into v_reference_id
  from public.exchange_rates e
  where e.is_approved and e.rate_date <= v_at
    and ((e.from_currency_id = new.currency_id and e.to_currency_id = erp.base_currency_id())
      or (e.from_currency_id = erp.base_currency_id() and e.to_currency_id = new.currency_id))
  order by e.rate_date desc, e.id desc
  limit 1;

  if v_reference_id is null then
    perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
      'لا يوجد سعر صرف معتمد يمكن استخدامه مرجعاً للسعر اليدوي');
  end if;

  new.exchange_rate := v_manual_rate;
  new.exchange_rate_reason := nullif(btrim(new.exchange_rate_reason), '');
  new.exchange_rate_reference := v_expected;
  new.exchange_rate_reference_id := v_reference_id;
  new.exchange_rate_set_by := v_user;
  return new;
end
$function$;

drop trigger if exists trg_00_fx_rate_guard on public.purchase_invoices;
create trigger trg_00_fx_rate_guard
before insert or update of currency_id, exchange_rate, invoice_date, exchange_rate_reason
on public.purchase_invoices
for each row execute function erp.purchase_invoice_fx_guard();

create or replace function erp.payment_line_guard()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_pid bigint;
  v_payment public.payments;
begin
  if new.parent_line_id is not null then
    select l.payment_id into v_pid
    from public.payment_lines l where l.id = new.parent_line_id;
    if v_pid is distinct from new.payment_id then
      perform erp.raise_err('ERP18','DOC_LINK_MISMATCH',
        'سطر الأصل يجب أن يتبع نفس الدفعة');
    end if;
  end if;

  select * into v_payment
  from public.payments p where p.id = new.payment_id;
  if v_payment.id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','الدفعة غير موجودة');
  end if;

  if v_payment.payment_type = 'REFUND'
     or v_payment.reversal_of_payment_id is not null then
    return new;
  end if;

  -- CHANGE_GIVEN is rated at the same payment timestamp as its receipt line.
  new.exchange_rate := erp.resolve_rate(
    new.currency_id, new.exchange_rate, v_payment.payment_date
  );
  return new;
end
$function$;

create or replace function erp.payment_allocation_guard()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_cur bigint;
  v_line public.payment_lines;
  v_parent public.payment_allocations;
  v_payment public.payments;
  v_cross_rate numeric;
  v_expected_settled numeric;
begin
  select * into v_payment
  from public.payments p where p.id = new.payment_id;
  if v_payment.id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','الدفعة غير موجودة');
  end if;

  v_cur := case
    when new.sale_id is not null then (select s.currency_id from public.sales s where s.id = new.sale_id)
    when new.purchase_invoice_id is not null then (select p.currency_id from public.purchase_invoices p where p.id = new.purchase_invoice_id)
    when new.sales_return_id is not null then (select r.currency_id from public.sales_returns r where r.id = new.sales_return_id)
    when new.purchase_return_id is not null then (select r.currency_id from public.purchase_returns r where r.id = new.purchase_return_id)
  end;
  if v_cur is not null and v_cur <> new.debt_currency_id then
    perform erp.raise_err('ERP10','CURRENCY_MISMATCH',
      'عملة الدين يجب أن تساوي عملة المستند المسدَّد');
  end if;

  if new.payment_line_id is not null then
    select * into v_line from public.payment_lines where id = new.payment_line_id;
    if v_line.payment_id <> new.payment_id then
      perform erp.raise_err('ERP18','DOC_LINK_MISMATCH',
        'سطر الدفع لا يتبع نفس الدفعة');
    end if;
    if v_line.currency_id <> new.source_currency_id then
      perform erp.raise_err('ERP10','CURRENCY_MISMATCH',
        'عملة المصدر يجب أن تساوي عملة سطر الدفع');
    end if;
  end if;

  if new.parent_allocation_id is not null then
    select * into v_parent from public.payment_allocations where id = new.parent_allocation_id;
    if v_parent.allocation_type is distinct from 'ADVANCE' then
      perform erp.raise_err('ERP18','DOC_LINK_MISMATCH',
        'التخصيص الأصل يجب أن يكون من نوع ADVANCE');
    end if;
  end if;

  if v_payment.status = 'DRAFT'
     and v_payment.payment_type <> 'REFUND'
     and v_payment.reversal_of_payment_id is null
     and new.allocation_type = 'DEBT' then
    if new.source_currency_id = new.debt_currency_id then
      if new.settled_amount <> new.source_amount then
        perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
          'المبلغ المسدَّد يختلف عن مبلغ المصدر بنفس العملة');
      end if;
      new.exchange_rate := null;
    else
      v_cross_rate :=
        erp.resolve_rate(new.source_currency_id, null, v_payment.payment_date)
        / erp.resolve_rate(new.debt_currency_id, null, v_payment.payment_date);

      if new.exchange_rate is not null
         and round(new.exchange_rate, 8) <> round(v_cross_rate, 8) then
        perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
          'سعر التخصيص لا يطابق سعر الصرف المعتمد');
      end if;

      v_expected_settled := erp.round_currency(
        new.source_amount * v_cross_rate, new.debt_currency_id
      );
      if new.settled_amount <> v_expected_settled then
        perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
          'المبلغ المسدَّد لا يطابق المبلغ المحسوب بالسعر المعتمد',
          format('expected=%s;given=%s;rate=%s',
            v_expected_settled,new.settled_amount,v_cross_rate));
      end if;
      new.exchange_rate := v_cross_rate;
    end if;
  end if;
  return new;
end
$function$;

create or replace function erp.money_transfer_guard()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_from bigint;
  v_to bigint;
begin
  select fa.currency_id into v_from
  from public.financial_accounts fa where fa.id = new.from_account_id;
  select fa.currency_id into v_to
  from public.financial_accounts fa where fa.id = new.to_account_id;

  if v_from is null or v_to is null then
    perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
      'الحسابان الماليان للتحويل غير صالحين');
  end if;

  if v_from = v_to then
    if new.from_amount <> new.to_amount then
      perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
        'الحسابان بنفس العملة: يجب تساوي المبلغين');
    end if;
    new.exchange_rate := null;
  else
    if new.from_amount <= 0 or new.to_amount <= 0 then
      perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
        'مبلغا التحويل يجب أن يكونا أكبر من صفر');
    end if;
    new.exchange_rate := new.to_amount / new.from_amount;
  end if;
  return new;
end
$function$;

create or replace function public.get_purchase_fx_rate(
  p_currency_id bigint,
  p_invoice_date date,
  p_branch_id bigint default null
) returns jsonb
language plpgsql stable security definer
set search_path to ''
as $function$
declare
  v_base bigint := erp.base_currency_id();
  v_user uuid := auth.uid();
  v_at timestamptz;
  v_rate numeric;
  v_rate_date timestamptz;
  v_rate_id bigint;
  v_source text;
  v_age numeric;
  v_max_age numeric;
  v_max_deviation numeric;
begin
  if v_user is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','تسجيل الدخول مطلوب');
  end if;
  perform erp.require_perm(array['purchasing.view','purchasing.create','purchasing.post']);

  if p_invoice_date is null
     or not exists (
       select 1 from public.currencies c
       where c.id=p_currency_id and c.is_active
     ) then
    perform erp.raise_err('ERP22','INVALID_STATE','عملة أو تاريخ فاتورة الشراء غير صالح');
  end if;

  v_max_age := erp.fx_max_age_hours(p_branch_id, v_user);
  v_max_deviation := erp.fx_max_deviation_percent(p_branch_id, v_user);

  if p_currency_id = v_base then
    return jsonb_build_object(
      'rate_id', null,
      'exchange_rate', 1,
      'rate_date', null,
      'source', 'base',
      'is_stale', false,
      'max_age_hours', v_max_age,
      'max_deviation_percent', v_max_deviation
    );
  end if;

  v_at := ((p_invoice_date + 1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE', p_branch_id, v_user), ''), 'UTC'))
    - interval '1 microsecond';

  select e.id, e.rate_date, e.source
    into v_rate_id, v_rate_date, v_source
  from public.exchange_rates e
  where e.is_approved and e.rate_date <= v_at
    and ((e.from_currency_id = p_currency_id and e.to_currency_id = v_base)
      or (e.from_currency_id = v_base and e.to_currency_id = p_currency_id))
  order by e.rate_date desc, e.id desc
  limit 1;

  v_rate := erp.get_rate(p_currency_id, v_base, v_at);
  if v_rate is null or v_rate_id is null then
    perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
      'لا يوجد سعر صرف معتمد لهذه العملة في تاريخ الفاتورة',
      format('currency_id=%s;invoice_date=%s', p_currency_id, p_invoice_date));
  end if;

  v_age := extract(epoch from (v_at - v_rate_date)) / 3600;
  return jsonb_build_object(
    'rate_id', v_rate_id,
    'exchange_rate', v_rate,
    'rate_date', v_rate_date,
    'source', v_source,
    'is_stale', v_age > v_max_age,
    'max_age_hours', v_max_age,
    'max_deviation_percent', v_max_deviation
  );
end
$function$;

revoke all on function public.get_purchase_fx_rate(bigint,date,bigint) from public, anon;
grant execute on function public.get_purchase_fx_rate(bigint,date,bigint) to authenticated;
revoke all on function erp.resolve_purchase_rate(bigint,numeric,timestamp with time zone,text,bigint,uuid) from public, anon, authenticated;
revoke all on function erp.fx_max_deviation_percent(bigint,uuid) from public, anon, authenticated;
revoke all on function erp.fx_max_age_hours(bigint,uuid) from public, anon, authenticated;

create or replace function public.save_purchase_invoice_draft(
  p_invoice_id bigint,
  p_header jsonb,
  p_items jsonb
) returns jsonb
language plpgsql
set search_path to ''
as $function$
declare
  v_old public.purchase_invoices;
  v_id bigint;
  v_supplier bigint;
  v_branch bigint;
  v_cur bigint;
  v_rate numeric;
  v_date date;
  v_due date;
  v_number text;
  v_notes text;
  v_disc numeric;
  v_rate_reason text;
  v_sub numeric := 0;
  v_tax numeric := 0;
  v_total numeric;
  it jsonb;
  v_item_id bigint;
  v_var bigint;
  v_wh bigint;
  v_qty numeric;
  v_cost numeric;
  v_ld numeric;
  v_taxrate bigint;
  v_tax_amt numeric;
  v_gross numeric;
  v_net numeric;
  v_inotes text;
  v_ids bigint[] := '{}';
  v_n int := 0;
  w public.warehouses;
begin
  perform erp.require_perm(array['purchasing.create','purchasing.post']);

  if p_header is null or jsonb_typeof(p_header) <> 'object' then
    perform erp.raise_err('ERP22','INVALID_STATE','رأس الفاتورة غير صالح');
  end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','الفاتورة بلا بنود');
  end if;
  if p_header ?| array[
    'subtotal','tax','total_amount','total_base','doc_status',
    'payment_status','posted_at','exchange_rate_reference',
    'exchange_rate_reference_id','exchange_rate_set_by'
  ] then
    perform erp.raise_err('ERP22','INVALID_STATE',
      'حقول المجاميع والحالة ومرجع السعر اليدوي تحسبها الخادم ولا تُرسل من العميل');
  end if;
  if exists (
    select 1 from jsonb_array_elements(p_items) e
    where e ?| array['total_cost','purchase_invoice_id']
  ) then
    perform erp.raise_err('ERP22','INVALID_STATE',
      'إجمالي البند يحسبه الخادم ولا يُرسل من العميل');
  end if;

  v_supplier := (p_header ->> 'supplier_id')::bigint;
  v_branch := (p_header ->> 'branch_id')::bigint;
  v_cur := (p_header ->> 'currency_id')::bigint;
  v_rate := nullif(p_header ->> 'exchange_rate', '')::numeric;
  v_date := (p_header ->> 'invoice_date')::date;
  v_due := (p_header ->> 'due_date')::date;
  v_number := nullif(btrim(p_header ->> 'invoice_number'), '');
  v_notes := nullif(btrim(p_header ->> 'notes'), '');
  v_disc := coalesce((p_header ->> 'discount')::numeric, 0);
  v_rate_reason := nullif(btrim(p_header ->> 'exchange_rate_reason'), '');

  if v_supplier is null or v_branch is null or v_cur is null or v_date is null then
    perform erp.raise_err('ERP22','INVALID_STATE',
      'المورد والفرع والعملة وتاريخ الفاتورة مطلوبة');
  end if;
  if v_rate is not null and v_rate <= 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','سعر الصرف يجب أن يكون موجباً');
  end if;
  if v_disc < 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','خصم الفاتورة لا يكون سالباً');
  end if;
  if v_due is not null and v_due < v_date then
    perform erp.raise_err('ERP22','INVALID_STATE','تاريخ الاستحقاق قبل تاريخ الفاتورة');
  end if;
  if not exists (
    select 1 from public.suppliers s where s.id = v_supplier and s.is_active
  ) then
    perform erp.raise_err('ERP22','INVALID_STATE','المورد غير موجود أو غير فعّال');
  end if;
  if not exists (select 1 from public.currencies c where c.id = v_cur) then
    perform erp.raise_err('ERP22','INVALID_STATE','العملة غير موجودة');
  end if;

  if p_invoice_id is not null then
    select * into v_old
    from public.purchase_invoices
    where id = p_invoice_id
    for update;
    if v_old.id is null then
      perform erp.raise_err('ERP22','INVALID_STATE','فاتورة الشراء غير موجودة');
    end if;
    if v_old.doc_status <> 'DRAFT' then
      perform erp.raise_err('ERP03','DOC_ITEMS_LOCKED',
        format('لا يمكن تعديل فاتورة حالتها %s', v_old.doc_status));
    end if;
    perform erp.require_branch(v_old.branch_id);
    if not (p_header ? 'exchange_rate_reason') then
      v_rate_reason := v_old.exchange_rate_reason;
    end if;
  end if;
  perform erp.require_branch(v_branch);

  -- Pass 1: validate every line and compute totals (no writes yet).
  for it in select e from jsonb_array_elements(p_items) e loop
    v_item_id := (it ->> 'id')::bigint;
    v_var := (it ->> 'variant_id')::bigint;
    v_wh := (it ->> 'warehouse_id')::bigint;
    v_qty := (it ->> 'quantity')::numeric;
    v_cost := (it ->> 'unit_cost')::numeric;
    v_ld := coalesce((it ->> 'discount')::numeric, 0);
    v_taxrate := (it ->> 'tax_rate_id')::bigint;
    v_tax_amt := round(coalesce((it ->> 'tax_amount')::numeric, 0), 4);

    if v_var is null or not exists (
      select 1 from public.product_variants pv
      where pv.id = v_var and pv.is_active
    ) then
      perform erp.raise_err('ERP22','INVALID_STATE','صنف غير موجود أو غير فعّال',
        format('variant_id=%s', coalesce(v_var::text,'null')));
    end if;
    select * into w from public.warehouses x where x.id = v_wh;
    if w.id is null or not w.is_active then
      perform erp.raise_err('ERP22','INVALID_STATE','المستودع غير موجود أو غير فعّال',
        format('warehouse_id=%s', coalesce(v_wh::text,'null')));
    end if;
    if w.branch_id is not null and w.branch_id <> v_branch then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','المستودع لا يتبع فرع الفاتورة',
        format('warehouse_id=%s;branch_id=%s', w.id, v_branch));
    end if;
    if v_qty is null or v_qty <= 0 then
      perform erp.raise_err('ERP22','INVALID_STATE','الكمية يجب أن تكون أكبر من صفر');
    end if;
    if v_cost is null or v_cost <= 0 then
      perform erp.raise_err('ERP22','INVALID_STATE','تكلفة الوحدة يجب أن تكون أكبر من صفر');
    end if;
    v_gross := round(v_qty * v_cost, 4);
    if v_ld < 0 or v_ld > v_gross then
      perform erp.raise_err('ERP22','INVALID_STATE','خصم البند غير صالح أو يتجاوز قيمته');
    end if;
    if v_tax_amt < 0 then
      perform erp.raise_err('ERP22','INVALID_STATE','ضريبة البند لا تكون سالبة');
    end if;
    if v_taxrate is not null and not exists (
      select 1 from public.tax_rates t where t.id = v_taxrate and t.is_active
    ) then
      perform erp.raise_err('ERP22','INVALID_STATE','معدل الضريبة غير موجود أو غير فعّال');
    end if;
    if v_item_id is not null then
      if v_item_id = any(v_ids) then
        perform erp.raise_err('ERP22','INVALID_STATE','بند مكرر في الطلب');
      end if;
      if p_invoice_id is null or not exists (
        select 1 from public.purchase_invoice_items i
        where i.id = v_item_id and i.purchase_invoice_id = p_invoice_id
      ) then
        perform erp.raise_err('ERP22','INVALID_STATE','بند لا يتبع هذه الفاتورة',
          format('item_id=%s', v_item_id));
      end if;
      v_ids := v_ids || v_item_id;
    end if;
    v_sub := v_sub + (v_gross - v_ld);
    v_tax := v_tax + v_tax_amt;
  end loop;

  if v_disc > v_sub then
    perform erp.raise_err('ERP22','INVALID_STATE','خصم الفاتورة يتجاوز إجمالي البنود');
  end if;
  v_total := v_sub - v_disc + v_tax;

  if p_invoice_id is null then
    insert into public.purchase_invoices(
      supplier_id, branch_id, currency_id, exchange_rate, exchange_rate_reason,
      invoice_number, invoice_date, due_date, subtotal, discount, tax,
      total_amount, notes
    )
    values (
      v_supplier, v_branch, v_cur, v_rate, v_rate_reason,
      v_number, v_date, v_due, v_sub, v_disc, v_tax, v_total, v_notes
    )
    returning id into v_id;
  else
    v_id := p_invoice_id;
    update public.purchase_invoices
       set supplier_id = v_supplier,
           branch_id = v_branch,
           currency_id = v_cur,
           exchange_rate = v_rate,
           exchange_rate_reason = v_rate_reason,
           invoice_number = v_number,
           invoice_date = v_date,
           due_date = v_due,
           subtotal = v_sub,
           discount = v_disc,
           tax = v_tax,
           total_amount = v_total,
           notes = v_notes
     where id = v_id;
  end if;

  for it in select e from jsonb_array_elements(p_items) e loop
    v_item_id := (it ->> 'id')::bigint;
    v_qty := (it ->> 'quantity')::numeric;
    v_cost := (it ->> 'unit_cost')::numeric;
    v_ld := coalesce((it ->> 'discount')::numeric, 0);
    v_tax_amt := round(coalesce((it ->> 'tax_amount')::numeric, 0), 4);
    v_net := round(v_qty * v_cost, 4) - v_ld;
    v_inotes := nullif(btrim(it ->> 'notes'), '');
    if v_item_id is not null then
      update public.purchase_invoice_items
         set variant_id = (it ->> 'variant_id')::bigint,
             warehouse_id = (it ->> 'warehouse_id')::bigint,
             quantity = v_qty,
             unit_cost = v_cost,
             discount = v_ld,
             tax_rate_id = (it ->> 'tax_rate_id')::bigint,
             tax_amount = v_tax_amt,
             total_cost = v_net + v_tax_amt,
             notes = v_inotes
       where id = v_item_id and purchase_invoice_id = v_id;
    else
      insert into public.purchase_invoice_items(
        purchase_invoice_id, variant_id, warehouse_id, quantity, unit_cost,
        discount, tax_rate_id, tax_amount, total_cost, notes
      )
      values (
        v_id, (it ->> 'variant_id')::bigint, (it ->> 'warehouse_id')::bigint,
        v_qty, v_cost, v_ld, (it ->> 'tax_rate_id')::bigint, v_tax_amt,
        v_net + v_tax_amt, v_inotes
      )
      returning id into v_item_id;
    end if;
    v_ids := v_ids || v_item_id;
    v_n := v_n + 1;
  end loop;

  if p_invoice_id is not null then
    delete from public.purchase_invoice_items
    where purchase_invoice_id = v_id and id <> all(v_ids);
  end if;

  return jsonb_build_object(
    'invoice_id', v_id, 'subtotal', v_sub, 'discount', v_disc,
    'tax', v_tax, 'total_amount', v_total, 'items', v_n
  );
exception
  when invalid_text_representation or numeric_value_out_of_range
    or datetime_field_overflow or invalid_datetime_format
    or null_value_not_allowed then
    perform erp.raise_err('ERP22','INVALID_STATE',
      'بيانات الفاتورة غير صالحة (نوع أو قيمة غير صحيحة)', sqlerrm);
    return null;
end
$function$;

create or replace function public.post_purchase_invoice(p_invoice_id bigint)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  p public.purchase_invoices;
  it record;
  v_rate numeric;
  v_rate_at timestamptz;
  v_party bigint;
  v_sub numeric;
  v_tax numeric;
  v_net numeric;
  v_alloc numeric;
  v_cost numeric;
  v_unit numeric;
  v_inv numeric := 0;
  v_lines jsonb;
  v_jid bigint;
  v_date date;
begin
  select * into p
  from public.purchase_invoices
  where id = p_invoice_id
  for update;
  if p.id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','فاتورة الشراء غير موجودة');
  end if;
  perform erp.require_perm(array['purchasing.post']);
  perform erp.require_branch(p.branch_id);
  if p.doc_status <> 'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION',
      format('لا يمكن ترحيل فاتورة حالتها %s', p.doc_status));
  end if;
  if not exists (
    select 1 from public.purchase_invoice_items where purchase_invoice_id = p.id
  ) then
    perform erp.raise_err('ERP22','INVALID_STATE','الفاتورة بلا بنود');
  end if;
  if exists (
    select 1 from public.purchase_invoice_items
    where purchase_invoice_id = p.id and discount > round(quantity * unit_cost, 4)
  ) then
    perform erp.raise_err('ERP22','INVALID_STATE','خصم بند يتجاوز قيمته');
  end if;

  select coalesce(sum(round(quantity * unit_cost, 4) - discount), 0),
         coalesce(sum(tax_amount), 0)
    into v_sub, v_tax
  from public.purchase_invoice_items
  where purchase_invoice_id = p.id;
  if abs(p.subtotal - v_sub) > 0.01 or abs(p.tax - v_tax) > 0.01 then
    perform erp.raise_err('ERP22','INVALID_STATE','مجاميع الفاتورة لا تطابق بنودها',
      format('header_subtotal=%s;items=%s;header_tax=%s;items_tax=%s',
        p.subtotal, v_sub, p.tax, v_tax));
  end if;
  if p.discount > v_sub then
    perform erp.raise_err('ERP22','INVALID_STATE','خصم الفاتورة يتجاوز إجمالي البنود');
  end if;

  v_rate_at := ((p.invoice_date + 1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE', p.branch_id, auth.uid()), ''), 'UTC'))
    - interval '1 microsecond';

  if p.exchange_rate_set_by is not null then
    if nullif(btrim(p.exchange_rate_reason), '') is null
       or p.exchange_rate_reference is null
       or p.exchange_rate_reference_id is null then
      perform erp.raise_err('ERP22','INVALID_STATE',
        'بيانات اعتماد سعر الصرف اليدوي غير مكتملة');
    end if;
    v_rate := p.exchange_rate;
  else
    v_rate := erp.resolve_rate(p.currency_id, p.exchange_rate, v_rate_at);
  end if;

  v_date := p.invoice_date;
  select s.party_id into v_party
  from public.suppliers s where s.id = p.supplier_id;
  perform erp.sys_begin();

  for it in
    select * from public.purchase_invoice_items
    where purchase_invoice_id = p.id
    order by id
  loop
    v_net := round(it.quantity * it.unit_cost, 4) - it.discount;
    v_alloc := case when v_sub > 0 then round(p.discount * v_net / v_sub, 4) else 0 end;
    v_cost := v_net - v_alloc;
    v_unit := round(v_cost / it.quantity, 4);
    perform erp.apply_purchase_cost(it.variant_id, it.quantity, round(v_unit * v_rate, 4));
    perform erp.stock_move(
      it.variant_id, it.warehouse_id, 'PURCHASE_IN', it.quantity,
      v_unit, p.currency_id, 'PURCHASE', p.id, it.id, now()
    );
    update public.purchase_invoice_items
       set total_cost = v_net + it.tax_amount
     where id = it.id;
    v_inv := v_inv + v_cost;
  end loop;

  v_lines := jsonb_build_array(
    jsonb_build_object('acct', erp.gl('INVENTORY', p.branch_id),
      'cur', p.currency_id, 'rate', v_rate, 'd', v_inv, 'desc', 'مشتريات مخزون'),
    jsonb_build_object('acct', erp.gl('TAX_INPUT', p.branch_id),
      'cur', p.currency_id, 'rate', v_rate, 'd', p.tax, 'desc', 'ضريبة المشتريات'),
    jsonb_build_object('acct', erp.gl('AP_SUPPLIERS', p.branch_id),
      'party', v_party, 'cur', p.currency_id, 'rate', v_rate,
      'c', p.total_amount, 'plug', true,
      'desc', 'ذمة مورد ' || coalesce(p.invoice_number, p.id::text))
  );
  v_jid := erp.post_journal(
    v_date, p.branch_id,
    'فاتورة شراء ' || coalesce(p.invoice_number, p.id::text),
    'PURCHASE', p.id, v_lines
  );

  if p.total_amount > 0 then
    perform erp.ledger_add(
      v_party, p.currency_id, 'PURCHASE', 0, p.total_amount,
      'PURCHASE', p.id, v_date::timestamptz
    );
  end if;

  update public.purchase_invoices
     set exchange_rate = v_rate,
         total_base = round(p.total_amount * v_rate, 4),
         doc_status = 'POSTED',
         posted_at = now(),
         payment_status = case when p.total_amount = 0 then 'PAID' else p.payment_status end
   where id = p.id;

  return jsonb_build_object(
    'invoice_id', p.id, 'invoice_number', p.invoice_number,
    'total_amount', p.total_amount,
    'total_base', round(p.total_amount * v_rate, 4),
    'inventory_value', v_inv, 'journal_id', v_jid
  );
end
$function$;

create or replace function public.refresh_draft_line_prices(
  p_sale_id bigint,
  p_line_ids bigint[] default null
) returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  s public.sales;
  it record;
  v_new numeric;
  v_rate numeric;
  v_head_rate numeric;
  v_unit numeric;
  v_updated int := 0;
  v_unchanged int := 0;
  v_failed jsonb := '[]'::jsonb;
begin
  select * into s
  from public.sales sa
  where sa.id = p_sale_id
  for update;
  if s.id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','فاتورة البيع غير موجودة');
  end if;
  perform erp.require_perm(array['sales.create']);
  perform erp.require_branch(s.branch_id);
  if s.doc_status <> 'DRAFT' then
    perform erp.raise_err('ERP03','DOC_ITEMS_LOCKED',
      'لا يمكن تحديث أسعار فاتورة ليست مسودة');
  end if;
  if s.price_list_id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','الفاتورة بلا قائمة أسعار');
  end if;

  v_head_rate := erp.resolve_rate(s.currency_id, null, s.sale_date);
  update public.sales set exchange_rate = v_head_rate where id = s.id;

  for it in
    select i.*
    from public.sale_items i
    where i.sale_id = s.id and (p_line_ids is null or i.id = any(p_line_ids))
    order by i.id
  loop
    begin
      select r.amount into v_new
      from public.resolve_price(
        it.variant_id, s.price_list_id, it.list_price_currency_id, s.sale_date
      ) r;
      if v_new is null then
        v_failed := v_failed || jsonb_build_object('line_id', it.id, 'reason', 'NOT_FOUND');
        continue;
      end if;

      if it.list_price_currency_id = s.currency_id then
        v_rate := null;
        v_unit := erp.round_currency(v_new, s.currency_id);
      else
        v_rate :=
          erp.resolve_rate(it.list_price_currency_id, null, s.sale_date)
          / v_head_rate;
        v_unit := erp.round_currency(v_new * v_rate, s.currency_id);
      end if;

      if abs(v_new - it.list_price) <= erp.rounding_tolerance(it.list_price_currency_id)
         and (
           (v_rate is null and it.price_exchange_rate is null)
           or (v_rate is not null and it.price_exchange_rate is not null
             and round(v_rate,8)=round(it.price_exchange_rate,8))
         )
         and abs(v_unit - it.unit_price) <= erp.rounding_tolerance(s.currency_id) then
        v_unchanged := v_unchanged + 1;
        continue;
      end if;

      update public.sale_items
         set list_price = v_new,
             price_exchange_rate = v_rate,
             unit_price = v_unit
       where id = it.id;
      v_updated := v_updated + 1;
    exception when others then
      v_failed := v_failed || jsonb_build_object('line_id', it.id, 'reason', sqlerrm);
    end;
  end loop;

  return jsonb_build_object(
    'sale_id', s.id, 'updated', v_updated,
    'unchanged', v_unchanged, 'failed', v_failed
  );
end
$function$;

create or replace function erp.post_payment_core(p_payment_id bigint)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  pay public.payments;
  ln record;
  al record;
  rs public.payment_reasons;
  v_par record;
  v_rem record;
  v_base bigint := erp.base_currency_id();
  v_date date;
  v_exp text;
  v_pdir text;
  v_rate numeric;
  v_amt_base numeric;
  v_lines jsonb := '[]'::jsonb;
  v_net_in numeric := 0;
  v_alloc_sum numeric := 0;
  v_nlines int := 0;
  v_nalloc int := 0;
  v_party bigint;
  v_docrate numeric;
  v_doc_cur bigint;
  v_doc_party bigint;
  v_doc_status text;
  v_doc_kind text;
  v_acct bigint;
  v_line_rate numeric;
  v_credit boolean;
  v_dbase numeric;
  v_plugged boolean := false;
  v_used numeric;
  v_dr numeric;
  v_cr numeric;
  v_diff numeric;
  v_jid bigint;
  v_ref_total numeric;
  v_ret_total numeric;
  v_tol_d numeric;
  v_cross_rate numeric;
  v_expected_settled numeric;
begin
  select * into pay
  from public.payments
  where id = p_payment_id
  for update;
  if pay.id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','الدفعة غير موجودة');
  end if;
  perform erp.require_perm(array['finance.payments']);
  perform erp.require_branch(pay.branch_id);
  if pay.status <> 'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION',
      format('لا يمكن ترحيل دفعة حالتها %s', pay.status));
  end if;
  perform erp.assert_session_open(pay.pos_session_id);
  v_date := erp.local_date(pay.payment_date);
  perform erp.sys_begin();

  if pay.payment_type in ('EMPLOYEE_PAYMENT','OWNER_WITHDRAWAL','OWNER_CONTRIBUTION') then
    select * into rs from public.payment_reasons where id = pay.reason_id;
    if rs.id is null or rs.gl_account_id is null then
      perform erp.raise_err('ERP17','REASON_MISMATCH',
        'هذا النوع من الدفعات يتطلب سبباً مرتبطاً بحساب محاسبي');
    end if;
    if exists (
      select 1 from public.payment_allocations where payment_id = pay.id
    ) then
      perform erp.raise_err('ERP22','INVALID_STATE',
        'لا تُخصَّص هذه الدفعة على مستندات');
    end if;
  end if;
  if not exists (select 1 from public.payment_lines where payment_id = pay.id)
     and not exists (
       select 1 from public.payment_allocations
       where payment_id = pay.id and allocation_type = 'ADVANCE_APPLICATION'
     ) then
    perform erp.raise_err('ERP22','INVALID_STATE','الدفعة بلا أسطر نقدية');
  end if;

  -- ===== الأسطر النقدية =====
  for ln in
    select l.*, f.gl_account_id as f_gl, f.is_active as f_active
    from public.payment_lines l
    join public.financial_accounts f on f.id = l.financial_account_id
    where l.payment_id = pay.id
    order by l.id
  loop
    v_nlines := v_nlines + 1;
    if ln.line_type = 'CHANGE_GIVEN' then
      select direction into v_pdir
      from public.payment_lines where id = ln.parent_line_id;
      if ln.direction = v_pdir then
        perform erp.raise_err('ERP22','INVALID_STATE',
          'اتجاه سطر الباقي يجب أن يعاكس اتجاه السطر الأصل',
          'line_id=' || ln.id);
      end if;
    else
      v_exp := case pay.payment_type
        when 'CUSTOMER_RECEIPT' then 'IN'
        when 'SUPPLIER_PAYMENT' then 'OUT'
        when 'EMPLOYEE_PAYMENT' then 'OUT'
        when 'OWNER_WITHDRAWAL' then 'OUT'
        when 'OWNER_CONTRIBUTION' then 'IN'
        when 'REFUND' then case ln.line_type
          when 'CUSTOMER_REFUND' then 'OUT'
          when 'SUPPLIER_REFUND' then 'IN'
        end
      end;
      if v_exp is null or ln.direction <> v_exp then
        perform erp.raise_err('ERP22','INVALID_STATE',
          format('اتجاه السطر لا يناسب نوع الدفعة %s', pay.payment_type),
          'line_id=' || ln.id);
      end if;
    end if;
    if not ln.f_active then
      perform erp.raise_err('ERP20','ACCOUNT_TYPE_INVALID',
        'الحساب المالي غير فعّال','line_id=' || ln.id);
    end if;
    if ln.f_gl is null then
      perform erp.raise_err('ERP22','INVALID_STATE',
        'الحساب المالي غير مرتبط بحساب محاسبي',
        'financial_account_id=' || ln.financial_account_id);
    end if;

    if pay.payment_type = 'REFUND' or pay.reversal_of_payment_id is not null then
      v_rate := case when ln.currency_id = v_base then 1 else ln.exchange_rate end;
      if v_rate is null or v_rate <= 0 then
        perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
          'سعر الصرف الأصلي لسطر الاسترداد غير موجود',
          'line_id=' || ln.id);
      end if;
    else
      v_rate := erp.resolve_rate(ln.currency_id, ln.exchange_rate, pay.payment_date);
    end if;

    v_amt_base := round(ln.amount * v_rate, 4);
    update public.payment_lines set exchange_rate = v_rate where id = ln.id;
    insert into public.financial_transactions (
      financial_account_id, transaction_type, direction, amount, currency_id,
      pos_session_id, source_payment_line_id, reference_type, reference_id,
      transaction_date, notes
    )
    values (
      ln.financial_account_id, 'PAYMENT', ln.direction, ln.amount, ln.currency_id,
      pay.pos_session_id, ln.id, 'PAYMENT', pay.id, pay.payment_date, ln.notes
    );
    v_lines := v_lines || erp.jl_line(
      ln.f_gl, null, ln.currency_id, v_rate, ln.amount,
      ln.direction = 'OUT', v_amt_base, 'حركة نقدية'
    );
    v_net_in := v_net_in + case when ln.direction = 'IN' then v_amt_base else -v_amt_base end;
    if rs.id is not null then
      v_lines := v_lines || erp.jl_line(
        rs.gl_account_id, pay.party_id, ln.currency_id, v_rate, ln.amount,
        ln.direction = 'IN', v_amt_base, rs.name
      );
    end if;
  end loop;

  -- ===== التخصيصات =====
  if rs.id is null then
    for al in
      select a.*, l.direction as l_dir, l.line_type as l_type, l.exchange_rate as l_rate
      from public.payment_allocations a
      left join public.payment_lines l on l.id = a.payment_line_id
      where a.payment_id = pay.id
      order by a.id
    loop
      v_nalloc := v_nalloc + 1;
      if not (
        (pay.payment_type = 'CUSTOMER_RECEIPT'
          and ((al.allocation_type = 'DEBT' and al.sale_id is not null)
            or al.allocation_type = 'ADVANCE'
            or (al.allocation_type = 'ADVANCE_APPLICATION' and al.sale_id is not null)))
        or
        (pay.payment_type = 'SUPPLIER_PAYMENT'
          and ((al.allocation_type = 'DEBT' and al.purchase_invoice_id is not null)
            or al.allocation_type = 'ADVANCE'
            or (al.allocation_type = 'ADVANCE_APPLICATION' and al.purchase_invoice_id is not null)))
        or
        (pay.payment_type = 'REFUND' and al.allocation_type = 'REFUND'
          and ((al.l_type = 'CUSTOMER_REFUND' and al.sales_return_id is not null)
            or (al.l_type = 'SUPPLIER_REFUND' and al.purchase_return_id is not null)))
      ) then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH',
          'نوع التخصيص أو المستند لا يناسب نوع الدفعة',
          'allocation_id=' || al.id);
      end if;
      if al.allocation_type = 'ADVANCE_APPLICATION' then
        if al.payment_line_id is not null then
          perform erp.raise_err('ERP18','DOC_LINK_MISMATCH',
            'تطبيق السلفة لا يرتبط بسطر نقدي');
        end if;
      elsif al.payment_line_id is null then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH',
          'التخصيص يتطلب سطر دفع','allocation_id=' || al.id);
      end if;

      v_doc_party := null;
      v_docrate := null;
      v_doc_cur := null;
      v_doc_status := null;
      v_acct := null;
      if al.sale_id is not null then
        select s.currency_id, s.exchange_rate, s.doc_status, c.party_id
          into v_doc_cur, v_docrate, v_doc_status, v_doc_party
        from public.sales s
        left join public.customers c on c.id = s.customer_id
        where s.id = al.sale_id;
        v_acct := erp.gl('AR_CUSTOMERS', pay.branch_id);
      elsif al.purchase_invoice_id is not null then
        select p.currency_id, p.exchange_rate, p.doc_status, sp.party_id
          into v_doc_cur, v_docrate, v_doc_status, v_doc_party
        from public.purchase_invoices p
        left join public.suppliers sp on sp.id = p.supplier_id
        where p.id = al.purchase_invoice_id;
        v_acct := erp.gl('AP_SUPPLIERS', pay.branch_id);
      elsif al.sales_return_id is not null then
        select r.currency_id, s.exchange_rate, r.status, c.party_id
          into v_doc_cur, v_docrate, v_doc_status, v_doc_party
        from public.sales_returns r
        join public.sales s on s.id = r.sale_id
        left join public.customers c on c.id = s.customer_id
        where r.id = al.sales_return_id;
        v_acct := erp.gl('AR_CUSTOMERS', pay.branch_id);
      elsif al.purchase_return_id is not null then
        select r.currency_id, p.exchange_rate, r.status, sp.party_id
          into v_doc_cur, v_docrate, v_doc_status, v_doc_party
        from public.purchase_returns r
        join public.purchase_invoices p on p.id = r.purchase_invoice_id
        left join public.suppliers sp on sp.id = p.supplier_id
        where r.id = al.purchase_return_id;
        v_acct := erp.gl('AP_SUPPLIERS', pay.branch_id);
      end if;
      if al.allocation_type in ('DEBT','ADVANCE_APPLICATION')
         and v_doc_status is distinct from 'POSTED' then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH',
          'لا يُسدَّد إلا مستند مُرحَّل','allocation_id=' || al.id);
      end if;
      if al.allocation_type = 'REFUND' and v_doc_status not in ('DRAFT','POSTED') then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH',
          'المرتجع ملغى','allocation_id=' || al.id);
      end if;
      v_party := coalesce(al.party_id, pay.party_id, v_doc_party);
      if v_doc_party is not null and v_party is distinct from v_doc_party then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH',
          'طرف الدفعة لا يطابق طرف المستند','allocation_id=' || al.id);
      end if;

      if al.allocation_type = 'ADVANCE' then
        if al.debt_currency_id <> al.source_currency_id
           or al.settled_amount <> al.source_amount then
          perform erp.raise_err('ERP10','CURRENCY_MISMATCH',
            'السلفة تُسجَّل بعملة الدفع نفسها','allocation_id=' || al.id);
        end if;
        if v_party is null then
          perform erp.raise_err('ERP22','INVALID_STATE','السلفة تتطلب طرفاً محدداً');
        end if;
      elsif al.allocation_type in ('ADVANCE_APPLICATION','REFUND')
         or pay.payment_type = 'REFUND'
         or pay.reversal_of_payment_id is not null then
        null;
      elsif al.source_currency_id = al.debt_currency_id then
        if al.settled_amount <> al.source_amount then
          perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
            'المبلغ المسدَّد يختلف عن مبلغ المصدر بنفس العملة',
            'allocation_id=' || al.id);
        end if;
      else
        v_cross_rate :=
          erp.resolve_rate(al.source_currency_id, null, pay.payment_date)
          / erp.resolve_rate(al.debt_currency_id, null, pay.payment_date);
        v_expected_settled := erp.round_currency(
          al.source_amount * v_cross_rate, al.debt_currency_id
        );
        if al.exchange_rate is null
           or round(al.exchange_rate,8) <> round(v_cross_rate,8)
           or al.settled_amount <> v_expected_settled then
          perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
            'سعر الصرف أو مبلغ التسوية لا يطابق السعر المعتمد',
            format('allocation_id=%s;expected_rate=%s;given_rate=%s;expected_settled=%s;given_settled=%s',
              al.id,v_cross_rate,al.exchange_rate,v_expected_settled,al.settled_amount));
        end if;
      end if;

      if al.allocation_type = 'ADVANCE_APPLICATION' then
        select pa.*, pl.exchange_rate as p_rate, pp.status as p_status,
               pp.payment_type as p_ptype,
               coalesce(pa.party_id, pp.party_id) as p_party
          into v_par
        from public.payment_allocations pa
        join public.payments pp on pp.id = pa.payment_id
        left join public.payment_lines pl on pl.id = pa.payment_line_id
        where pa.id = al.parent_allocation_id;
        if v_par.id is null or v_par.p_status <> 'POSTED'
           or v_par.p_ptype <> pay.payment_type
           or v_par.p_party is distinct from v_party
           or v_par.source_currency_id <> al.source_currency_id then
          perform erp.raise_err('ERP18','DOC_LINK_MISMATCH',
            'السلفة الأصل غير صالحة للتطبيق (غير مُرحَّلة/طرف/عملة/نوع)',
            'allocation_id=' || al.id);
        end if;
        select coalesce(sum(c.source_amount), 0) into v_used
        from public.payment_allocations c
        join public.payments cp on cp.id = c.payment_id
        where c.parent_allocation_id = v_par.id
          and c.allocation_type = 'ADVANCE_APPLICATION'
          and cp.status = 'POSTED';
        if v_used + al.source_amount > v_par.source_amount + 0.0001 then
          perform erp.raise_err('ERP22','INVALID_STATE',
            'المبلغ المطبَّق يتجاوز رصيد السلفة',
            format('advance=%s;used=%s;requested=%s',
              v_par.source_amount, v_used, al.source_amount));
        end if;
        v_lines := v_lines
          || erp.jl_line(
            erp.gl(case when pay.payment_type = 'CUSTOMER_RECEIPT'
              then 'CUSTOMER_ADVANCES' else 'SUPPLIER_ADVANCES' end, pay.branch_id),
            v_party, al.source_currency_id, v_par.p_rate, al.source_amount,
            pay.payment_type <> 'CUSTOMER_RECEIPT',
            round(al.source_amount * v_par.p_rate, 4), 'تطبيق سلفة'
          )
          || erp.jl_line(
            v_acct, v_party, al.debt_currency_id, v_docrate, al.settled_amount,
            pay.payment_type = 'CUSTOMER_RECEIPT',
            round(al.settled_amount * v_docrate, 4), 'تسديد بسلفة', not v_plugged
          );
        v_plugged := true;
        if pay.payment_type = 'CUSTOMER_RECEIPT' then
          perform erp.ledger_add(v_party, al.source_currency_id, 'ADVANCE',
            al.source_amount, 0, 'PAYMENT', pay.id, pay.payment_date);
          perform erp.ledger_add(v_party, al.debt_currency_id, 'PAYMENT',
            0, al.settled_amount, 'PAYMENT', pay.id, pay.payment_date);
        else
          perform erp.ledger_add(v_party, al.source_currency_id, 'ADVANCE',
            0, al.source_amount, 'PAYMENT', pay.id, pay.payment_date);
          perform erp.ledger_add(v_party, al.debt_currency_id, 'PAYMENT',
            al.settled_amount, 0, 'PAYMENT', pay.id, pay.payment_date);
        end if;
      else
        v_line_rate := al.l_rate;
        v_alloc_sum := v_alloc_sum
          + case when al.l_dir = 'IN' then 1 else -1 end
            * round(al.source_amount * v_line_rate, 4);
        v_credit := (al.l_dir = 'IN');
        if al.allocation_type = 'ADVANCE' then
          v_lines := v_lines || erp.jl_line(
            erp.gl(case when pay.payment_type = 'CUSTOMER_RECEIPT'
              then 'CUSTOMER_ADVANCES' else 'SUPPLIER_ADVANCES' end, pay.branch_id),
            v_party, al.source_currency_id, v_line_rate, al.source_amount,
            v_credit, round(al.source_amount * v_line_rate, 4), 'سلفة', not v_plugged
          );
          perform erp.ledger_add(
            v_party, al.source_currency_id, 'ADVANCE',
            case when v_credit then 0 else al.source_amount end,
            case when v_credit then al.source_amount else 0 end,
            'PAYMENT', pay.id, pay.payment_date
          );
        else
          v_lines := v_lines || erp.jl_line(
            v_acct, v_party, al.debt_currency_id, v_docrate, al.settled_amount,
            v_credit, round(al.settled_amount * v_docrate, 4),
            'تسوية ذمة', not v_plugged
          );
          perform erp.ledger_add(
            v_party, al.debt_currency_id, 'PAYMENT',
            case when v_credit then 0 else al.settled_amount end,
            case when v_credit then al.settled_amount else 0 end,
            'PAYMENT', pay.id, pay.payment_date
          );
        end if;
        v_plugged := true;
      end if;
    end loop;

    v_tol_d := erp.rounding_tolerance(v_base) * greatest(v_nlines,1);
    if v_nlines > 0 and abs(v_net_in - v_alloc_sum) > v_tol_d then
      perform erp.raise_err('ERP22','INVALID_STATE',
        'المبالغ النقدية غير مخصَّصة بالكامل على مستندات/سلفة',
        format('cash_net_base=%s;allocated_base=%s;tolerance=%s',
          v_net_in, v_alloc_sum, v_tol_d));
    end if;

    for v_rem in
      select 'SALE' as k, sale_id as id, sum(settled_amount) as s
      from public.payment_allocations
      where payment_id = pay.id and sale_id is not null
        and allocation_type in ('DEBT','ADVANCE_APPLICATION')
      group by sale_id
      union all
      select 'PURCHASE', purchase_invoice_id, sum(settled_amount)
      from public.payment_allocations
      where payment_id = pay.id and purchase_invoice_id is not null
        and allocation_type in ('DEBT','ADVANCE_APPLICATION')
      group by purchase_invoice_id
    loop
      select o_due, o_paid, o_cur
        into v_ret_total, v_ref_total, v_doc_cur
      from erp.doc_due_paid(v_rem.k, v_rem.id);
      if v_rem.s > (v_ret_total - v_ref_total) + erp.rounding_tolerance(v_doc_cur) then
        perform erp.raise_err('ERP22','INVALID_STATE',
          'المبلغ المخصَّص يتجاوز المتبقي على المستند',
          format('doc=%s:%s;remaining=%s;allocated=%s',
            v_rem.k, v_rem.id, v_ret_total - v_ref_total, v_rem.s));
      end if;
    end loop;
  end if;

  select coalesce(sum((e ->> 'db')::numeric), 0),
         coalesce(sum((e ->> 'cb')::numeric), 0)
    into v_dr, v_cr
  from jsonb_array_elements(v_lines) e;
  v_diff := v_dr - v_cr;
  if v_diff > 0.001 then
    v_lines := v_lines || erp.jl_line(
      erp.gl('FX_GAIN', pay.branch_id), null, v_base, 1,
      v_diff, true, v_diff, 'أرباح فروق العملة'
    );
  elsif v_diff < -0.001 then
    v_lines := v_lines || erp.jl_line(
      erp.gl('FX_LOSS', pay.branch_id), null, v_base, 1,
      -v_diff, false, -v_diff, 'خسائر فروق العملة'
    );
  end if;

  v_jid := erp.post_journal(v_date, pay.branch_id, 'دفعة #' || pay.id,
    'PAYMENT', pay.id, v_lines);
  update public.payments set status = 'POSTED' where id = pay.id;

  for v_rem in
    select distinct 'SALE' as k, sale_id as id
    from public.payment_allocations
    where payment_id = pay.id and sale_id is not null
    union
    select 'PURCHASE', purchase_invoice_id
    from public.payment_allocations
    where payment_id = pay.id and purchase_invoice_id is not null
  loop
    perform erp.refresh_payment_status(v_rem.k, v_rem.id);
  end loop;

  return jsonb_build_object(
    'payment_id', pay.id, 'lines', v_nlines, 'allocations', v_nalloc,
    'fx_difference_base', round(v_diff, 4), 'journal_id', v_jid
  );
end
$function$;

-- post_journal accepts caller-supplied rates and is an internal posting primitive.
-- The app has no direct caller; posting RPCs execute it as their definer.
revoke all on function erp.post_journal(date,bigint,text,text,bigint,jsonb,bigint)
  from public, anon, authenticated;
grant execute on function erp.post_journal(date,bigint,text,text,bigint,jsonb,bigint)
  to service_role;

notify pgrst, 'reload schema';