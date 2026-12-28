-- PROPOSED rollback, removes exactly the introduced block, leaves later unrelated changes intact.
begin;
do $patch$
declare def text;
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
  if length(def)-length(replace(def,addition,''))<>length(addition) then
    raise exception 'Owner payment guard rollback: expected one exact block';
  end if;
  execute replace(def, addition, '');
end $patch$;
commit;
