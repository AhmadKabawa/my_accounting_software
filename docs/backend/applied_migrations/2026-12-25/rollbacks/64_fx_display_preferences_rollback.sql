-- Revert only original global default and newly added RPCs.
-- User or branch preferences and all policy rows are retained.
do $$
declare v_usd bigint; v_syp bigint;
begin
  select id into strict v_usd from public.currencies where code='USD';
  select id into strict v_syp from public.currencies where code='SYP';
  update public.display_preferences set primary_currency_id=v_syp,secondary_currency_id=v_usd
    where scope_type='GLOBAL' and primary_currency_id=v_usd and secondary_currency_id=v_syp;
end $$;
drop function public.set_user_display_preferences(bigint,bigint,text,text,bigint);
drop function public.get_display_preferences(bigint);
drop function public.set_fx_side_policy(text,text);
drop function public.get_fx_side_policy();
