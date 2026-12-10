-- CAT-02 model-code save wrapper correction.
-- 05: explicitly type JSONB key-removal operands.
-- 06: parenthesize -> extraction before subtraction (PostgreSQL operator precedence).
create or replace function public.save_product_definition(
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
    v_header := ((p_payload->'header') - 'generate_model_code'::text - 'model_code'::text)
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
