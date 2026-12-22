begin;

do $$
declare
  result jsonb;
begin
  result := erp.normalize_print_prices('{
    "items": [{"prices": [
      {"status":"ok","values":[{"status":"ok","amount":null}]},
      {"status":"ok","values":[{"status":"ok","amount":0},{"status":"ok","amount":null}]},
      {"status":"ok","values":[{"status":"rate_missing","amount":null}]}
    ]}]
  }'::jsonb);
  assert result #>> '{items,0,prices,0,status}' = 'missing';
  assert result #>> '{items,0,prices,0,values,0,status}' = 'missing';
  assert result #>> '{items,0,prices,1,status}' = 'ok';
  assert result #>> '{items,0,prices,1,values,0,amount}' = '0';
  assert result #>> '{items,0,prices,1,values,1,status}' = 'missing';
  assert result #>> '{items,0,prices,2,values,0,status}' = 'rate_missing';
  assert not has_function_privilege(
    'authenticated',
    'erp.get_product_print_data_internal(bigint[],bigint[],bigint[],timestamptz)',
    'EXECUTE'
  );
end;
$$;

rollback;
