-- CAT-02: server-owned model code allocation.
-- Schema inspection on the active test project found no empty/duplicate model_code
-- values, no model_code-specific trigger, and no unique index. Existing codes are
-- retained unchanged. Brand prefix is the normalized uppercase brands.slug because
-- brands has no dedicated code column.
begin;

create table erp.product_model_code_counters (
  prefix text primary key,
  last_value integer not null check (last_value >= 0),
  updated_at timestamptz not null default now()
);

alter table erp.product_model_code_counters enable row level security;
revoke all on table erp.product_model_code_counters
  from public, anon, authenticated, service_role;

create or replace function erp.product_model_code_prefix(p_brand_id bigint)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_slug text;
  v_prefix text;
begin
  if p_brand_id is null then
    return 'GEN';
  end if;

  select b.slug into v_slug
    from public.brands b
   where b.id = p_brand_id;

  if not found then
    perform erp.raise_err(
      'ERP22', 'INVALID_STATE', 'الماركة المحددة غير موجودة',
      'brand_id=' || p_brand_id::text
    );
  end if;

  v_prefix := upper(btrim(regexp_replace(coalesce(v_slug, ''), '[^A-Za-z0-9]+', '-', 'g'), '-'));
  if v_prefix is null or v_prefix = '' then
    return 'GEN';
  end if;
  if length(v_prefix) > 94 then
    perform erp.raise_err(
      'ERP22', 'INVALID_STATE', 'رمز الماركة أطول من الحد المسموح لرمز الموديل',
      'brand slug prefix length=' || length(v_prefix)::text
    );
  end if;
  return v_prefix;
end;
$$;

revoke all on function erp.product_model_code_prefix(bigint)
  from public, anon, authenticated, service_role;

create or replace function erp.next_product_model_code(p_brand_id bigint)
returns text
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_prefix text;
  v_sequence integer;
  v_code text;
begin
  perform erp.require_perm(array['catalog.manage']);
  v_prefix := erp.product_model_code_prefix(p_brand_id);

  loop
    insert into erp.product_model_code_counters(prefix, last_value)
    values (v_prefix, 1)
    on conflict (prefix) do update
      set last_value = erp.product_model_code_counters.last_value + 1,
          updated_at = now()
    returning last_value into v_sequence;

    if v_sequence > 99999 then
      perform erp.raise_err(
        'ERP22', 'INVALID_STATE', 'نفد التسلسل المتاح لرمز الموديل',
        'prefix=' || v_prefix
      );
    end if;

    v_code := v_prefix || '-' || lpad(v_sequence::text, 5, '0');
    if not exists (
      select 1 from public.products p where p.model_code = v_code
    ) then
      return v_code;
    end if;
  end loop;
end;
$$;

revoke all on function erp.next_product_model_code(bigint)
  from public, anon, authenticated, service_role;

create or replace function erp.preview_product_model_code(p_brand_id bigint)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_prefix text;
  v_sequence integer;
  v_code text;
begin
  perform erp.require_perm(array['catalog.manage']);
  v_prefix := erp.product_model_code_prefix(p_brand_id);

  select coalesce(c.last_value, 0) + 1
    into v_sequence
    from (select 1) seed
    left join erp.product_model_code_counters c on c.prefix = v_prefix;

  loop
    if v_sequence > 99999 then
      perform erp.raise_err(
        'ERP22', 'INVALID_STATE', 'نفد التسلسل المتاح لرمز الموديل',
        'prefix=' || v_prefix
      );
    end if;
    v_code := v_prefix || '-' || lpad(v_sequence::text, 5, '0');
    if not exists (
      select 1 from public.products p where p.model_code = v_code
    ) then
      return v_code;
    end if;
    v_sequence := v_sequence + 1;
  end loop;
end;
$$;

revoke all on function erp.preview_product_model_code(bigint)
  from public, anon, authenticated, service_role;

create or replace function public.suggest_product_model_code(p_brand_id bigint)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform erp.require_perm(array['catalog.manage']);
  return jsonb_build_object(
    'model_code',
    erp.preview_product_model_code(p_brand_id)
  );
end;
$$;

revoke all on function public.suggest_product_model_code(bigint)
  from public, anon;
grant execute on function public.suggest_product_model_code(bigint)
  to authenticated, service_role;

-- The read-only inspection found zero duplicate non-NULL codes and zero blank
-- or whitespace-only values. The partial index is therefore safe to create.
create unique index ux_products_model_code
  on public.products (model_code)
  where model_code is not null;

-- Keep the existing implementation authoritative for all product-draft logic;
-- this wrapper only normalizes model_code and allocates a generated code.
alter function public.create_product_draft(jsonb, jsonb, bigint[], boolean, boolean)
  rename to create_product_draft_before_model_code;

revoke all on function public.create_product_draft_before_model_code(jsonb, jsonb, bigint[], boolean, boolean)
  from public, anon, authenticated, service_role;

create function public.create_product_draft(
  p_header jsonb,
  p_categories jsonb default '[]'::jsonb,
  p_gender_ids bigint[] default '{}'::bigint[],
  p_copy_size_groups boolean default true,
  p_copy_sizes boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_header jsonb;
  v_brand_id bigint;
  v_model_code text;
  v_result jsonb;
  v_constraint text;
  v_generate boolean;
begin
  perform erp.require_perm(array['catalog.manage']);

  if p_header is null or jsonb_typeof(p_header) <> 'object' then
    return public.create_product_draft_before_model_code(
      p_header, p_categories, p_gender_ids, p_copy_size_groups, p_copy_sizes
    );
  end if;

  v_generate := coalesce((p_header->>'generate_model_code')::boolean, false);
  v_brand_id := nullif(p_header->>'brand_id', '')::bigint;

  if v_generate then
    loop
      v_model_code := erp.next_product_model_code(v_brand_id);
      v_header := (p_header - 'generate_model_code'::text::text - 'model_code'::text::text)
        || jsonb_build_object('model_code', v_model_code);
      begin
        v_result := public.create_product_draft_before_model_code(
          v_header, p_categories, p_gender_ids, p_copy_size_groups, p_copy_sizes
        );
        return v_result || jsonb_build_object('model_code', v_model_code);
      exception when unique_violation then
        get stacked diagnostics v_constraint = constraint_name;
        if v_constraint = 'ux_products_model_code' then
          continue;
        end if;
        raise;
      end;
    end loop;
  end if;

  v_header := (p_header - 'generate_model_code'::text::text - 'model_code'::text::text)
    || jsonb_build_object(
      'model_code',
      nullif(btrim(p_header->>'model_code'), '')
    );
  v_result := public.create_product_draft_before_model_code(
    v_header, p_categories, p_gender_ids, p_copy_size_groups, p_copy_sizes
  );
  select p.model_code into v_model_code
    from public.products p
   where p.id = (v_result->>'product_id')::bigint;
  return v_result || jsonb_build_object('model_code', v_model_code);
end;
$$;

revoke all on function public.create_product_draft(jsonb, jsonb, bigint[], boolean, boolean)
  from public, anon;
grant execute on function public.create_product_draft(jsonb, jsonb, bigint[], boolean, boolean)
  to authenticated, service_role;

-- The full B-57 RPC resolves public.save_product_definition by name at runtime,
-- so it now routes through this wrapper without changing its established phases.
alter function public.save_product_definition(bigint, timestamptz, jsonb)
  rename to save_product_definition_before_model_code;

revoke all on function public.save_product_definition_before_model_code(bigint, timestamptz, jsonb)
  from public, anon, authenticated, service_role;

create function public.save_product_definition(
  p_product_id bigint,
  p_expected_updated_at timestamptz,
  p_payload jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_payload jsonb;
  v_header jsonb;
  v_brand_id bigint;
  v_model_code text;
  v_result jsonb;
  v_constraint text;
  v_generate boolean;
begin
  perform erp.require_perm(array['catalog.manage']);

  if p_payload is null
     or jsonb_typeof(p_payload) <> 'object'
     or jsonb_typeof(p_payload->'header') <> 'object' then
    return public.save_product_definition_before_model_code(
      p_product_id, p_expected_updated_at, p_payload
    );
  end if;

  v_header := p_payload->'header';
  v_generate := coalesce((v_header->>'generate_model_code')::boolean, false);

  if not v_generate then
    v_header := v_header - 'generate_model_code'::text;
    if v_header ? 'model_code' then
      v_header := (v_header - 'model_code'::text)
        || jsonb_build_object(
          'model_code',
          nullif(btrim(v_header->>'model_code'), '')
        );
    end if;
    v_payload := jsonb_set(p_payload, '{header}', v_header, false);
    v_result := public.save_product_definition_before_model_code(
      p_product_id, p_expected_updated_at, v_payload
    );
    select p.model_code into v_model_code
      from public.products p
     where p.id = p_product_id;
    return v_result || jsonb_build_object('model_code', v_model_code);
  end if;

  if v_header ? 'brand_id' then
    v_brand_id := nullif(v_header->>'brand_id', '')::bigint;
  else
    select p.brand_id into v_brand_id
      from public.products p
     where p.id = p_product_id;
  end if;

  loop
    v_model_code := erp.next_product_model_code(v_brand_id);
    v_header := (p_payload->'header' - 'generate_model_code'::text::text - 'model_code'::text::text)
      || jsonb_build_object('model_code', v_model_code);
    v_payload := jsonb_set(p_payload, '{header}', v_header, false);
    begin
      v_result := public.save_product_definition_before_model_code(
        p_product_id, p_expected_updated_at, v_payload
      );
      return v_result || jsonb_build_object('model_code', v_model_code);
    exception when unique_violation then
      get stacked diagnostics v_constraint = constraint_name;
      if v_constraint = 'ux_products_model_code' then
        continue;
      end if;
      raise;
    end;
  end loop;
end;
$$;

revoke all on function public.save_product_definition(bigint, timestamptz, jsonb)
  from public, anon;
grant execute on function public.save_product_definition(bigint, timestamptz, jsonb)
  to authenticated, service_role;

commit;
