begin;
drop function if exists public.pos_closed_shift_detail(bigint);
drop function if exists public.pos_shift_history_entry(bigint);
drop function if exists public.pos_shift_history_options(text,text,integer);
drop function if exists public.pos_shift_history(jsonb);
drop function if exists erp.pos_history_rows();
commit;
