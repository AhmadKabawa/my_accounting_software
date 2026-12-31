begin;
drop function public.branch_finance_activity(bigint,text,date,date,bigint[]);
notify pgrst, 'reload schema';
commit;
