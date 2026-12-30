-- Review before use. Never discard nonempty request history: replay safety matters.
-- Run/test only on disposable test project. Not executed in this verification.
begin;
do $$ begin
 if exists(select 1 from erp.employee_create_requests) then
   raise exception 'Employee request history is not empty; owner-approved migration needed';
 end if;
end $$;
drop function public.create_employee_atomic(uuid,bigint,bigint,text,text,text,text,date,boolean);
drop table erp.employee_create_requests;
notify pgrst, 'reload schema';
commit;
