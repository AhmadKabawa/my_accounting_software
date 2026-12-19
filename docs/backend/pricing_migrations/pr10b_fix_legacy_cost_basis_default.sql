alter table public.price_rules alter column cost_basis drop default;
notify pgrst, 'reload schema';