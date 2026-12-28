-- Proposed rollback, not executed.
begin;
drop function if exists public.owner_active_share();
commit;
