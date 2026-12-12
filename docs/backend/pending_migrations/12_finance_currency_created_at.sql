-- Migration 12 — currencies.created_at
-- Applied previously to test project mgtkjmkaydqrugvhplci; reference SQL only.
-- Do not execute as part of this repository synchronization task.
begin;

alter table public.currencies
  add column if not exists created_at timestamptz not null default now();

notify pgrst, 'reload schema';

commit;
