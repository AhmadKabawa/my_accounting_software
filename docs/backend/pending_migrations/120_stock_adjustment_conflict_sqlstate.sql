-- Test-only candidate. Preserve error messages, details and grants.
begin;
set local lock_timeout = '4s';
do $guard$
begin
  if not exists (
    select from pg_proc p
    where p.oid=to_regprocedure('public.post_stock_adjustment(bigint)')
      and p.prosecdef and has_function_privilege('authenticated',p.oid,'execute')
      and not has_function_privilege('anon',p.oid,'execute')
      and p.prosrc=$expected_0$
declare
  a public.stock_adjustments; w public.warehouses; i record;
  v_base bigint := erp.base_currency_id(); v_cost numeric; v_val numeric;
  v_gain numeric := 0; v_loss numeric := 0; v_moves int := 0; v_jid bigint; v_lines jsonb; v_changed jsonb;
begin
  perform erp.require_perm(array['inventory.adjust']);
  select d.* into a from public.stock_adjustments d where d.id=p_adjustment_id
    and ((auth.uid() is null and erp.is_service_context()) or erp.can_access_warehouse(d.warehouse_id,true)) for update;
  if a.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Document unavailable in operating scope'); end if;
  if a.status <> 'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يمكن ترحيل تسوية جرد حالتها %s', a.status));
  end if;
  select * into w from public.warehouses where id = a.warehouse_id;
  if w.id is null or not w.is_active then
    perform erp.raise_err('ERP22','INVALID_STATE','المستودع غير موجود أو غير فعّال');
  end if;
  if not exists (select 1 from public.stock_adjustment_items where stock_adjustment_id = a.id) then
    perform erp.raise_err('ERP22','INVALID_STATE','تسوية الجرد بلا بنود');
  end if;
  perform erp.assert_period_open(erp.local_date(a.adjustment_date));

  -- Lock children and balance keys in deterministic order. An absent key
  -- is materialized at zero so concurrent stock_move upserts cannot race
  -- between the check and the posting. Failure rolls back these inserts.
  perform 1 from public.stock_adjustment_items
    where stock_adjustment_id = a.id order by variant_id for update;
  for i in select variant_id from public.stock_adjustment_items
    where stock_adjustment_id = a.id order by variant_id
  loop
    insert into public.inventory_balances(warehouse_id,variant_id,quantity_on_hand)
      values(a.warehouse_id,i.variant_id,0)
      on conflict (variant_id,warehouse_id) do nothing;
    perform 1 from public.inventory_balances
      where warehouse_id = a.warehouse_id and variant_id = i.variant_id for update;
  end loop;
  select jsonb_agg(si.variant_id order by si.variant_id) into v_changed
    from public.stock_adjustment_items si
    join public.inventory_balances b on b.variant_id = si.variant_id and b.warehouse_id = a.warehouse_id
    where si.stock_adjustment_id = a.id and b.quantity_on_hand <> si.system_quantity;
  if v_changed is not null then
    raise exception using message = 'STOCK_CHANGED', detail = jsonb_build_object('variant_ids',v_changed)::text;
  end if;

  perform erp.sys_begin();

  for i in select * from public.stock_adjustment_items
            where stock_adjustment_id = a.id and difference_quantity <> 0 order by id
  loop
    v_cost := coalesce(i.unit_cost, erp.variant_cost_base(i.variant_id));
    if v_cost is null then
      perform erp.raise_err('ERP22','INVALID_STATE','لا توجد تكلفة لتقييم فرق الجرد: حدّد unit_cost في البند',
        format('item_id=%s;variant_id=%s', i.id, i.variant_id));
    end if;
    v_val := round(abs(i.difference_quantity) * v_cost, 4);
    if i.difference_quantity > 0 then
      perform erp.stock_move(i.variant_id, a.warehouse_id, 'ADJUSTMENT_IN', i.difference_quantity, v_cost, v_base,
                             'STOCK_ADJ', a.id, i.id, a.adjustment_date);
      v_gain := v_gain + v_val;
    else
      perform erp.stock_move(i.variant_id, a.warehouse_id, 'ADJUSTMENT_OUT', -i.difference_quantity, v_cost, v_base,
                             'STOCK_ADJ', a.id, i.id, a.adjustment_date);
      v_loss := v_loss + v_val;
    end if;
    v_moves := v_moves + 1;
  end loop;

  if v_moves = 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','لا توجد فروقات في بنود الجرد لترحيلها (ألغِ المستند بدلاً من ترحيله)');
  end if;
  if v_gain + v_loss = 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','قيمة فروقات الجرد صفر: تعذّر توليد القيد');
  end if;

  v_lines := jsonb_build_array(
    jsonb_build_object('acct', erp.gl('INVENTORY', w.branch_id),            'd', v_gain, 'desc', 'زيادة جرد'),
    jsonb_build_object('acct', erp.gl('INVENTORY_ADJUSTMENT', w.branch_id), 'c', v_gain, 'desc', 'زيادة جرد'),
    jsonb_build_object('acct', erp.gl('INVENTORY_ADJUSTMENT', w.branch_id), 'd', v_loss, 'desc', 'نقص جرد'),
    jsonb_build_object('acct', erp.gl('INVENTORY', w.branch_id),            'c', v_loss, 'desc', 'نقص جرد'));
  v_jid := erp.post_journal(erp.local_date(a.adjustment_date), w.branch_id, 'تسوية جرد ' || a.adjustment_number,
                            'STOCK_ADJ', a.id, v_lines);

  update public.stock_adjustments set status = 'POSTED', posted_at = now() where id = a.id;
  return jsonb_build_object('adjustment_id', a.id, 'movements', v_moves, 'gain_base', case when erp.has_permission('costs.view') or (auth.uid() is null and erp.is_service_context()) then v_gain else null end, 'loss_base', case when erp.has_permission('costs.view') or (auth.uid() is null and erp.is_service_context()) then v_loss else null end, 'journal_id', v_jid);
end $expected_0$
  ) then raise exception 'Stock adjustment baseline drift: post'; end if;
  if not exists (
    select from pg_proc p
    where p.oid=to_regprocedure('public.save_stock_adjustment(bigint,jsonb,jsonb,timestamp with time zone)')
      and p.prosecdef and has_function_privilege('authenticated',p.oid,'execute')
      and not has_function_privilege('anon',p.oid,'execute')
      and p.prosrc=$expected_1$
declare
  a public.stock_adjustments;
  v_uuid uuid := (p_header->>'uuid')::uuid;
  v_wh bigint := (p_header->>'warehouse_id')::bigint;
  v_date timestamptz := (p_header->>'adjustment_date')::timestamptz;
  v_reason text := p_header->>'reason';
  v_notes text := nullif(btrim(p_header->>'notes'), '');
  v_item jsonb;
  v_variant bigint;
  v_count numeric;
  v_system numeric;
  v_existing boolean := false;
  v_result jsonb;
begin
  perform erp.require_perm(array['inventory.adjust']);
  if v_uuid is null or v_wh is null or v_date is null
     or v_reason is null or v_reason not in ('COUNT_CORRECTION','DAMAGE','LOSS','FOUND','OTHER')
     or (v_reason = 'OTHER' and v_notes is null)
     or erp.local_date(v_date) > erp.local_date()
     or jsonb_typeof(p_items) is distinct from 'array' then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid stock count draft');
  end if;
  perform erp.require_warehouse(v_wh);
  if not exists (select 1 from public.warehouses where id = v_wh and is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','Inactive warehouse');
  end if;

  -- Serialize retries for the same client UUID (including before insertion).
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_uuid::text, 0));
  if p_id is null then
    select * into a from public.stock_adjustments where uuid = v_uuid for update;
    if found then
      perform erp.require_warehouse(a.warehouse_id);
      if a.created_by is distinct from auth.uid() or a.warehouse_id <> v_wh then
        perform erp.raise_err('ERP16','PERMISSION_DENIED','Invalid draft identity');
      end if;
      if a.status <> 'DRAFT' then
        perform erp.raise_err('ERP01','DOC_LOCKED','Draft is locked');
      end if;
      v_existing := true;
    else
      insert into public.stock_adjustments(uuid, warehouse_id, adjustment_date, reason, notes)
      values(v_uuid, v_wh, v_date, v_reason, v_notes) returning * into a;
    end if;
  else
    select * into a from public.stock_adjustments where id = p_id for update;
    if a.id is null then
      perform erp.raise_err('ERP22','INVALID_STATE','Stock count not found');
    end if;
    perform erp.require_warehouse(a.warehouse_id);
    if a.status <> 'DRAFT' then
      perform erp.raise_err('ERP01','DOC_LOCKED','Draft is locked');
    end if;
    if a.uuid is distinct from v_uuid or a.updated_at is distinct from p_expected_updated_at then
      raise exception using message = 'ERP22', detail = 'STOCK_ADJUSTMENT_VERSION_CONFLICT';
    end if;
    -- Cost from another warehouse must not be copied.
    if a.warehouse_id <> v_wh then
      delete from public.stock_adjustment_items where stock_adjustment_id = a.id;
    end if;
    update public.stock_adjustments
       set warehouse_id = v_wh, adjustment_date = v_date, reason = v_reason, notes = v_notes
     where id = a.id returning * into a;
  end if;

  if not v_existing then
    if exists (
      select 1 from jsonb_array_elements(p_items) j
      group by (j->>'variant_id')::bigint having count(*) > 1
    ) then
      perform erp.raise_err('ERP22','INVALID_STATE','Duplicate variant');
    end if;

    -- Replace the snapshot; omitted costs on retained variants stay unchanged.
    delete from public.stock_adjustment_items si
     where si.stock_adjustment_id = a.id
       and not exists (select 1 from jsonb_array_elements(p_items) j
                       where (j->>'variant_id')::bigint = si.variant_id);
    for v_item in select value from jsonb_array_elements(p_items) order by (value->>'variant_id')::bigint loop
      v_variant := (v_item->>'variant_id')::bigint;
      v_count := (v_item->>'counted_quantity')::numeric;
      if v_variant is null or v_count is null or v_count < 0
         or v_count <> round(v_count,4) or v_count::text in ('NaN','Infinity','-Infinity') then
        perform erp.raise_err('ERP22','INVALID_STATE','Invalid counted quantity');
      end if;
      if v_item ? 'unit_cost' then
        perform erp.require_perm(array['costs.view']);
        if (v_item->>'unit_cost') is null or (v_item->>'unit_cost')::numeric < 0
           or (v_item->>'unit_cost') in ('NaN','Infinity','-Infinity') then
          perform erp.raise_err('ERP22','INVALID_STATE','Invalid unit cost');
        end if;
      end if;
      select coalesce((select quantity_on_hand from public.inventory_balances
         where warehouse_id = v_wh and variant_id = v_variant), 0) into v_system;
      insert into public.stock_adjustment_items as si
        (stock_adjustment_id, variant_id, system_quantity, counted_quantity, unit_cost, notes)
      values(a.id, v_variant, v_system, v_count, (v_item->>'unit_cost')::numeric, nullif(btrim(v_item->>'notes'),''))
      on conflict (stock_adjustment_id, variant_id) do update set
        system_quantity = excluded.system_quantity, counted_quantity = excluded.counted_quantity,
        notes = excluded.notes,
        unit_cost = case when v_item ? 'unit_cost' then excluded.unit_cost else si.unit_cost end;
    end loop;
  end if;
  -- Explicit projection: no unit_cost in the RPC response.
  select coalesce(jsonb_agg(jsonb_build_object(
    'variant_id',variant_id,'system_quantity',system_quantity::text,
    'counted_quantity',counted_quantity::text,'difference_quantity',difference_quantity::text,
    'notes',notes) order by id),'[]'::jsonb)
  into v_result from public.stock_adjustment_items where stock_adjustment_id = a.id;
  return jsonb_build_object('id',a.id,'adjustment_number',a.adjustment_number,
      'updated_at',a.updated_at,'uuid',a.uuid,'items',v_result);
end $expected_1$
  ) then raise exception 'Stock adjustment baseline drift: save'; end if;
end $guard$;
CREATE OR REPLACE FUNCTION public.post_stock_adjustment(p_adjustment_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  a public.stock_adjustments; w public.warehouses; i record;
  v_base bigint := erp.base_currency_id(); v_cost numeric; v_val numeric;
  v_gain numeric := 0; v_loss numeric := 0; v_moves int := 0; v_jid bigint; v_lines jsonb; v_changed jsonb;
begin
  perform erp.require_perm(array['inventory.adjust']);
  select d.* into a from public.stock_adjustments d where d.id=p_adjustment_id
    and ((auth.uid() is null and erp.is_service_context()) or erp.can_access_warehouse(d.warehouse_id,true)) for update;
  if a.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Document unavailable in operating scope'); end if;
  if a.status <> 'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يمكن ترحيل تسوية جرد حالتها %s', a.status));
  end if;
  select * into w from public.warehouses where id = a.warehouse_id;
  if w.id is null or not w.is_active then
    perform erp.raise_err('ERP22','INVALID_STATE','المستودع غير موجود أو غير فعّال');
  end if;
  if not exists (select 1 from public.stock_adjustment_items where stock_adjustment_id = a.id) then
    perform erp.raise_err('ERP22','INVALID_STATE','تسوية الجرد بلا بنود');
  end if;
  perform erp.assert_period_open(erp.local_date(a.adjustment_date));

  -- Lock children and balance keys in deterministic order. An absent key
  -- is materialized at zero so concurrent stock_move upserts cannot race
  -- between the check and the posting. Failure rolls back these inserts.
  perform 1 from public.stock_adjustment_items
    where stock_adjustment_id = a.id order by variant_id for update;
  for i in select variant_id from public.stock_adjustment_items
    where stock_adjustment_id = a.id order by variant_id
  loop
    insert into public.inventory_balances(warehouse_id,variant_id,quantity_on_hand)
      values(a.warehouse_id,i.variant_id,0)
      on conflict (variant_id,warehouse_id) do nothing;
    perform 1 from public.inventory_balances
      where warehouse_id = a.warehouse_id and variant_id = i.variant_id for update;
  end loop;
  select jsonb_agg(si.variant_id order by si.variant_id) into v_changed
    from public.stock_adjustment_items si
    join public.inventory_balances b on b.variant_id = si.variant_id and b.warehouse_id = a.warehouse_id
    where si.stock_adjustment_id = a.id and b.quantity_on_hand <> si.system_quantity;
  if v_changed is not null then
    raise exception using errcode = 'ERP22', message = 'STOCK_CHANGED', detail = jsonb_build_object('variant_ids',v_changed)::text;
  end if;

  perform erp.sys_begin();

  for i in select * from public.stock_adjustment_items
            where stock_adjustment_id = a.id and difference_quantity <> 0 order by id
  loop
    v_cost := coalesce(i.unit_cost, erp.variant_cost_base(i.variant_id));
    if v_cost is null then
      perform erp.raise_err('ERP22','INVALID_STATE','لا توجد تكلفة لتقييم فرق الجرد: حدّد unit_cost في البند',
        format('item_id=%s;variant_id=%s', i.id, i.variant_id));
    end if;
    v_val := round(abs(i.difference_quantity) * v_cost, 4);
    if i.difference_quantity > 0 then
      perform erp.stock_move(i.variant_id, a.warehouse_id, 'ADJUSTMENT_IN', i.difference_quantity, v_cost, v_base,
                             'STOCK_ADJ', a.id, i.id, a.adjustment_date);
      v_gain := v_gain + v_val;
    else
      perform erp.stock_move(i.variant_id, a.warehouse_id, 'ADJUSTMENT_OUT', -i.difference_quantity, v_cost, v_base,
                             'STOCK_ADJ', a.id, i.id, a.adjustment_date);
      v_loss := v_loss + v_val;
    end if;
    v_moves := v_moves + 1;
  end loop;

  if v_moves = 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','لا توجد فروقات في بنود الجرد لترحيلها (ألغِ المستند بدلاً من ترحيله)');
  end if;
  if v_gain + v_loss = 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','قيمة فروقات الجرد صفر: تعذّر توليد القيد');
  end if;

  v_lines := jsonb_build_array(
    jsonb_build_object('acct', erp.gl('INVENTORY', w.branch_id),            'd', v_gain, 'desc', 'زيادة جرد'),
    jsonb_build_object('acct', erp.gl('INVENTORY_ADJUSTMENT', w.branch_id), 'c', v_gain, 'desc', 'زيادة جرد'),
    jsonb_build_object('acct', erp.gl('INVENTORY_ADJUSTMENT', w.branch_id), 'd', v_loss, 'desc', 'نقص جرد'),
    jsonb_build_object('acct', erp.gl('INVENTORY', w.branch_id),            'c', v_loss, 'desc', 'نقص جرد'));
  v_jid := erp.post_journal(erp.local_date(a.adjustment_date), w.branch_id, 'تسوية جرد ' || a.adjustment_number,
                            'STOCK_ADJ', a.id, v_lines);

  update public.stock_adjustments set status = 'POSTED', posted_at = now() where id = a.id;
  return jsonb_build_object('adjustment_id', a.id, 'movements', v_moves, 'gain_base', case when erp.has_permission('costs.view') or (auth.uid() is null and erp.is_service_context()) then v_gain else null end, 'loss_base', case when erp.has_permission('costs.view') or (auth.uid() is null and erp.is_service_context()) then v_loss else null end, 'journal_id', v_jid);
end $function$;

CREATE OR REPLACE FUNCTION public.save_stock_adjustment(p_id bigint, p_header jsonb, p_items jsonb, p_expected_updated_at timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  a public.stock_adjustments;
  v_uuid uuid := (p_header->>'uuid')::uuid;
  v_wh bigint := (p_header->>'warehouse_id')::bigint;
  v_date timestamptz := (p_header->>'adjustment_date')::timestamptz;
  v_reason text := p_header->>'reason';
  v_notes text := nullif(btrim(p_header->>'notes'), '');
  v_item jsonb;
  v_variant bigint;
  v_count numeric;
  v_system numeric;
  v_existing boolean := false;
  v_result jsonb;
begin
  perform erp.require_perm(array['inventory.adjust']);
  if v_uuid is null or v_wh is null or v_date is null
     or v_reason is null or v_reason not in ('COUNT_CORRECTION','DAMAGE','LOSS','FOUND','OTHER')
     or (v_reason = 'OTHER' and v_notes is null)
     or erp.local_date(v_date) > erp.local_date()
     or jsonb_typeof(p_items) is distinct from 'array' then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid stock count draft');
  end if;
  perform erp.require_warehouse(v_wh);
  if not exists (select 1 from public.warehouses where id = v_wh and is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','Inactive warehouse');
  end if;

  -- Serialize retries for the same client UUID (including before insertion).
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_uuid::text, 0));
  if p_id is null then
    select * into a from public.stock_adjustments where uuid = v_uuid for update;
    if found then
      perform erp.require_warehouse(a.warehouse_id);
      if a.created_by is distinct from auth.uid() or a.warehouse_id <> v_wh then
        perform erp.raise_err('ERP16','PERMISSION_DENIED','Invalid draft identity');
      end if;
      if a.status <> 'DRAFT' then
        perform erp.raise_err('ERP01','DOC_LOCKED','Draft is locked');
      end if;
      v_existing := true;
    else
      insert into public.stock_adjustments(uuid, warehouse_id, adjustment_date, reason, notes)
      values(v_uuid, v_wh, v_date, v_reason, v_notes) returning * into a;
    end if;
  else
    select * into a from public.stock_adjustments where id = p_id for update;
    if a.id is null then
      perform erp.raise_err('ERP22','INVALID_STATE','Stock count not found');
    end if;
    perform erp.require_warehouse(a.warehouse_id);
    if a.status <> 'DRAFT' then
      perform erp.raise_err('ERP01','DOC_LOCKED','Draft is locked');
    end if;
    if a.uuid is distinct from v_uuid or a.updated_at is distinct from p_expected_updated_at then
      raise exception using errcode = 'ERP22', message = 'ERP22', detail = 'STOCK_ADJUSTMENT_VERSION_CONFLICT';
    end if;
    -- Cost from another warehouse must not be copied.
    if a.warehouse_id <> v_wh then
      delete from public.stock_adjustment_items where stock_adjustment_id = a.id;
    end if;
    update public.stock_adjustments
       set warehouse_id = v_wh, adjustment_date = v_date, reason = v_reason, notes = v_notes
     where id = a.id returning * into a;
  end if;

  if not v_existing then
    if exists (
      select 1 from jsonb_array_elements(p_items) j
      group by (j->>'variant_id')::bigint having count(*) > 1
    ) then
      perform erp.raise_err('ERP22','INVALID_STATE','Duplicate variant');
    end if;

    -- Replace the snapshot; omitted costs on retained variants stay unchanged.
    delete from public.stock_adjustment_items si
     where si.stock_adjustment_id = a.id
       and not exists (select 1 from jsonb_array_elements(p_items) j
                       where (j->>'variant_id')::bigint = si.variant_id);
    for v_item in select value from jsonb_array_elements(p_items) order by (value->>'variant_id')::bigint loop
      v_variant := (v_item->>'variant_id')::bigint;
      v_count := (v_item->>'counted_quantity')::numeric;
      if v_variant is null or v_count is null or v_count < 0
         or v_count <> round(v_count,4) or v_count::text in ('NaN','Infinity','-Infinity') then
        perform erp.raise_err('ERP22','INVALID_STATE','Invalid counted quantity');
      end if;
      if v_item ? 'unit_cost' then
        perform erp.require_perm(array['costs.view']);
        if (v_item->>'unit_cost') is null or (v_item->>'unit_cost')::numeric < 0
           or (v_item->>'unit_cost') in ('NaN','Infinity','-Infinity') then
          perform erp.raise_err('ERP22','INVALID_STATE','Invalid unit cost');
        end if;
      end if;
      select coalesce((select quantity_on_hand from public.inventory_balances
         where warehouse_id = v_wh and variant_id = v_variant), 0) into v_system;
      insert into public.stock_adjustment_items as si
        (stock_adjustment_id, variant_id, system_quantity, counted_quantity, unit_cost, notes)
      values(a.id, v_variant, v_system, v_count, (v_item->>'unit_cost')::numeric, nullif(btrim(v_item->>'notes'),''))
      on conflict (stock_adjustment_id, variant_id) do update set
        system_quantity = excluded.system_quantity, counted_quantity = excluded.counted_quantity,
        notes = excluded.notes,
        unit_cost = case when v_item ? 'unit_cost' then excluded.unit_cost else si.unit_cost end;
    end loop;
  end if;
  -- Explicit projection: no unit_cost in the RPC response.
  select coalesce(jsonb_agg(jsonb_build_object(
    'variant_id',variant_id,'system_quantity',system_quantity::text,
    'counted_quantity',counted_quantity::text,'difference_quantity',difference_quantity::text,
    'notes',notes) order by id),'[]'::jsonb)
  into v_result from public.stock_adjustment_items where stock_adjustment_id = a.id;
  return jsonb_build_object('id',a.id,'adjustment_number',a.adjustment_number,
      'updated_at',a.updated_at,'uuid',a.uuid,'items',v_result);
end $function$;
commit;
