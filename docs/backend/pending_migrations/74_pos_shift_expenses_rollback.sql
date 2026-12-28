begin;
drop function if exists public.pos_my_shift_expenses(bigint,text,text,integer,integer);
drop function if exists public.pos_post_expense(bigint,bigint);
drop function if exists public.pos_expense_context(bigint);
drop function if exists erp.pos_own_expense_shift(bigint,boolean);
commit;
