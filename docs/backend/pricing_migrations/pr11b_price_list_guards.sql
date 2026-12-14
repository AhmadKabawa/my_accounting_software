create or replace function erp.guard_price_list_update()
 returns trigger language plpgsql set search_path to 'public','pg_temp'
as $function$
begin
  if tg_op = 'INSERT' then
    if auth.uid() is not null and new.merged_into_id is not null then
      perform erp.raise_err('ERP22','INVALID_STATE','لا يمكن تعيين دمج قائمة الأسعار من التطبيق');
    end if;
    if new.is_default is true and new.is_active is false then
      raise exception 'An inactive price list cannot be inserted as the default'
        using errcode = '23514', constraint = 'price_list_default_must_be_active';
    end if;
    return new;
  end if;
  -- طلبات الـAPI فقط (الهجرات تعمل بلا auth.uid())
  if auth.uid() is not null then
    if new.merged_into_id is distinct from old.merged_into_id then
      perform erp.raise_err('ERP22','INVALID_STATE','لا يمكن تغيير دمج قائمة الأسعار من التطبيق');
    end if;
    if new.is_active is true and old.is_active is not true and old.merged_into_id is not null then
      perform erp.raise_err('ERP22','INVALID_STATE','لا يمكن تفعيل قائمة أسعار مدموجة');
    end if;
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
end $function$;

drop trigger trg_guard_price_list_update on public.price_lists;
create trigger trg_guard_price_list_update
  before update of currency_id, is_active, is_default, merged_into_id on public.price_lists
  for each row execute function erp.guard_price_list_update();

do $m$
declare d text; n text;
begin
  -- clear_variants_price: رفض القوائم غير الفعّالة أو المدموجة
  d := pg_get_functiondef('public.clear_variants_price(bigint[],bigint)'::regprocedure);
  n := replace(d, E'  select count(distinct x), count(distinct v.id)',
    E'  if not exists (select 1 from public.price_lists pl\n                  where pl.id = p_price_list_id and pl.is_active and pl.merged_into_id is null) then\n    perform erp.raise_err(''ERP22'',''INVALID_STATE'',''قائمة الأسعار غير فعّالة أو مدموجة'');\n  end if;\n\n  select count(distinct x), count(distinct v.id)');
  if n = d then raise exception 'patch clear_variants_price failed'; end if;
  execute n;

  d := pg_get_functiondef('erp.allowed_price_list_ids(bigint,bigint)'::regprocedure);
  n := replace(d, 'where pl.is_active', 'where pl.is_active and pl.merged_into_id is null');
  if n = d then raise exception 'patch allowed_price_list_ids failed'; end if;
  execute n;

  d := pg_get_functiondef('public.set_default_price_list(bigint)'::regprocedure);
  n := replace(d, E'  if not v_is_active then',
    E'  if exists (select 1 from public.price_lists where id = p_price_list_id and merged_into_id is not null) then\n    raise exception ''A merged price list cannot be the default''\n      using errcode = ''23514'';\n  end if;\n\n  if not v_is_active then');
  if n = d then raise exception 'patch set_default_price_list failed'; end if;
  execute n;
end $m$;