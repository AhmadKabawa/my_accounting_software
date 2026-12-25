-- Remove the timestamp-scoped FX quote endpoint.
do $preflight$
begin
  if to_regprocedure('public.get_fx_rate(bigint,timestamp with time zone,bigint)') is null then
    raise exception 'FX-02 rollback preflight failed: get_fx_rate is already absent';
  end if;
end
$preflight$;
drop function public.get_fx_rate(bigint,timestamp with time zone,bigint);
notify pgrst,'reload schema';
