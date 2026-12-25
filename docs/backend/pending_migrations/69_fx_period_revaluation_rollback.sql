do $$
begin
  if exists(select 1 from erp.fx_period_revaluations) then
    raise exception 'Revaluation drafts or posted history exist';
  end if;
end
$$;
drop function public.get_fx_period_revaluation(bigint,bigint);
drop function public.reverse_fx_period_revaluation(bigint,bigint);
drop function public.post_fx_period_revaluation(bigint,bigint);
drop function public.save_fx_period_revaluation(bigint,bigint);
drop function erp.fx_period_positions(bigint,date);
drop table erp.fx_period_revaluations;
notify pgrst,'reload schema';
