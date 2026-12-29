-- Additive RPC rollback: retain original unsorted RPCs. Not executed in this verification.
begin;
drop function public.get_product_cost_page_sorted(text,bigint,integer,integer,boolean,text);
drop function public.list_pricing_rules_sorted(text,bigint,text,integer,integer,text,boolean);
drop function public.get_cost_adjustment_batches_sorted(bigint,timestamptz,timestamptz,integer,text,boolean,bigint,timestamptz,bigint);
notify pgrst, 'reload schema';
commit;
