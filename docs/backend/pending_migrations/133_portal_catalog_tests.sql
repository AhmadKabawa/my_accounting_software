begin;
do $$
declare v jsonb; ctx jsonb;
begin
 foreach ctx in array array['{"mode":"hidden"}'::jsonb,'{"mode":"level","low_stock_threshold":3}'::jsonb] loop
  v:=erp.portal_stock(ctx,2);
  if v?'quantity' or v::text~*'cost|margin|reserved|on_hand' then raise exception 'stock leak'; end if;
 end loop;
 if erp.portal_stock('{"mode":"exact"}',1)->>'quantity'<>'1' then raise exception 'unexpected exact stock'; end if;
 if has_function_privilege('authenticated','erp.portal_catalog(bigint,jsonb,text,boolean)','execute') or
 has_function_privilege('anon','public.portal_scan(bigint,text,text)','execute') then raise exception 'unsafe role'; end if;
end $$;
rollback;
