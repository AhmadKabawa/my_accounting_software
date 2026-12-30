-- Execute in session A, then start session B while A is sleeping.
begin;
lock table public.inventory_balances in row exclusive mode;
select pg_sleep(22) /* b74_test_holding_stock_write_lock */;
rollback;
select 'writer transaction rolled back' result;