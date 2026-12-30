-- Test only on mgtkjmkaydqrugvhplci; existing authorized fixture.
begin;
set local role authenticated;
do $test$
declare sig text; s text; dir boolean; j jsonb;
begin
 foreach sig in array array['public.get_product_cost_page_sorted(text,bigint,integer,integer,boolean,text)','public.list_pricing_rules_sorted(text,bigint,text,integer,integer,text,boolean)','public.get_cost_adjustment_batches_sorted(bigint,timestamptz,timestamptz,integer,text,boolean,bigint,timestamptz,bigint)'] loop
 assert not has_function_privilege('anon',sig,'execute') and has_function_privilege('authenticated',sig,'execute');
 end loop;
 perform set_config('request.jwt.claims','{"sub":"e509914b-a309-4da1-8dab-210860c32e35","role":"authenticated"}',true);
 foreach dir in array array[true,false] loop
 foreach s in array array['updatedAt','productName'] loop
 j:=public.get_product_cost_page_sorted('',null,0,10,dir,s); assert j is not null;
 end loop;
 foreach s in array array['priority','name',null]::text[] loop
 perform * from public.list_pricing_rules_sorted(null,null,null,10,0,s,dir);
 end loop;
 foreach s in array array['date','product'] loop
 perform * from public.get_cost_adjustment_batches_sorted(null,null,null,10,s,dir,null,null,null);
 end loop;
 end loop;
 begin
 perform public.get_product_cost_page_sorted('',null,0,10,true,'invalid'); raise exception 'invalid cost sort accepted';
 exception when sqlstate 'ERP22' then null; end;
 begin
 perform * from public.list_pricing_rules_sorted(null,null,null,10,0,'invalid',true); raise exception 'invalid pricing sort accepted';
 exception when sqlstate 'ERP22' then null; end;
 begin
 perform * from public.get_cost_adjustment_batches_sorted(null,null,null,10,'date',false,1,null,null); raise exception 'invalid cursor accepted';
 exception when sqlstate 'ERP22' then null; end;
 perform set_config('request.jwt.claims','{"role":"authenticated"}',true);
 begin perform public.get_product_cost_page_sorted('',null,0,10,true,'updatedAt'); raise exception 'missing identity accepted';
 exception when sqlstate 'ERP16' then null; end;
 begin perform * from public.list_pricing_rules_sorted(null,null,null,10,0,'priority',true); raise exception 'missing identity accepted';
 exception when sqlstate 'ERP16' then null; end;
 begin perform * from public.get_cost_adjustment_batches_sorted(null,null,null,10,'date',false,null,null,null);
 if found then raise exception 'cost history leak'; end if;
 exception when sqlstate 'ERP16' or insufficient_privilege then null; end;
end $test$;
rollback;
