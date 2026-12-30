-- Approved test project. Read-only validator checks; no storage access changes.
begin read only;
do $setup$
declare valid_path text;
begin
  select name into valid_path from storage.objects
  where bucket_id='product-images' and btrim(name)<>'' and name not like '/%'
    and name not like '%..%' and length(name)<=500
  order by name limit 1;
  if valid_path is null then raise exception 'No eligible test object for positive control'; end if;
  perform set_config('closeout.test_image',valid_path,true);
end $setup$;
set local role authenticated;
do $verify$
begin
  perform erp.validate_image_path(current_setting('closeout.test_image'));
  begin
    perform erp.validate_image_path('');
    raise exception 'Blank image path unexpectedly accepted';
  exception when sqlstate 'ERP22' then null;
  end;
  begin
    perform erp.validate_image_path('backend-closeout-missing/'||gen_random_uuid()::text);
    raise exception 'Missing test object unexpectedly accepted';
  exception when sqlstate 'ERP22' then null;
  end;
end $verify$;
set local role authenticated;
do $permission$
begin
  perform set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
  perform set_config('request.jwt.claims','{"sub":"00000000-0000-0000-0000-000000000001","role":"authenticated"}',true);
  begin
    perform public.attach_product_image(0, current_setting('closeout.test_image'), null, null, false, 0);
    raise exception 'Product attachment unexpectedly permitted';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform public.attach_color_image(0, current_setting('closeout.test_image'), null, null, false, 0);
    raise exception 'Color attachment unexpectedly permitted';
  exception when sqlstate 'ERP16' then null;
  end;
end $permission$;
rollback;
select 'Validator cases and both attachment permission denials passed' as result;
