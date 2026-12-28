-- PROPOSED ONLY. No cash-drawer attribution change here; remains a separate backend policy.
-- Serialize the active-owner predicate against concurrent deactivation and preserve posting logic.
begin;
do $patch$
declare
  def text;
  anchor constant text := '  perform erp.assert_session_open(pay.pos_session_id);';
  addition constant text := $body$  if pay.payment_type in ('OWNER_WITHDRAWAL','OWNER_CONTRIBUTION') then
    perform erp.require_perm(array['owner.transactions']);
    perform o.id from public.owners o
      where o.party_id = pay.party_id and o.is_active
      for share;
    if not found then
      perform erp.raise_err('ERP22','INVALID_STATE','الطرف ليس مالكاً فعالاً','OWNER_INACTIVE');
    end if;
  end if;
$body$;
begin
  def := pg_get_functiondef('erp.post_payment_core(bigint)'::regprocedure);
  if length(def)-length(replace(def,anchor,''))<>length(anchor)
     or strpos(def, 'OWNER_INACTIVE')>0
     or strpos(def, 'perform erp.require_perm(array[''finance.payments'']);')=0
     or strpos(def, 'perform erp.require_branch(pay.branch_id);')=0 then
    raise exception 'Owner payment guard: posting core drift, review before installation';
  end if;
  execute replace(def, anchor, addition || anchor);
end $patch$;
commit;
