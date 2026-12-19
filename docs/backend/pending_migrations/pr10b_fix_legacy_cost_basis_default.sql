-- PR10b fix: cost_basis is a retired legacy column; a non-NULL default made
-- the INSERT guard reject save_pricing_rule even though the RPC omitted it.
-- Existing values are preserved; only the default is removed.
alter table public.price_rules alter column cost_basis drop default;
notify pgrst, 'reload schema';
