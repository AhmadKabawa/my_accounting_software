do $baseline$ begin
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.reverse_journal_entry(bigint,text)'::regprocedure)='2d01b1a80f2540613ba73ea40da71cb4', 'Reversal RPC baseline changed';
  assert exists(select 1 from pg_index i where i.indexrelid=to_regclass('public.ux_journal_entries_reversal_of') and i.indisunique and i.indisvalid), 'Unique reversal index is required';
end $baseline$;
create or replace function public.reverse_journal_entry(p_journal_id bigint,p_reason text default null)
returns jsonb language plpgsql volatile security definer set search_path='' as $reverse$
declare j public.journal_entries; reversal_id bigint;
begin
  perform erp.require_perm(array['accounting.post']);
  select e.* into j from public.journal_entries e where e.id=p_journal_id
    and ((auth.uid() is null and erp.is_service_context())
      or (e.branch_id is not null and erp.can_access_branch(e.branch_id,true))
      or (e.branch_id is null and not exists(select 1 from public.branches b
        where b.is_active and not erp.can_access_branch(b.id,true)))) for update;
  if j.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Journal unavailable in operating scope'); end if;
  if j.reversal_of_id is not null then perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','A reversal cannot be reversed'); end if;
  if j.source_id is not null then perform erp.raise_err('ERP22','INVALID_STATE','Reverse the linked document using its own operation'); end if;

  -- The original row lock serializes creation and replay. Return the
  -- existing posted reversal even if the current period later closed.
  select e.id into reversal_id from public.journal_entries e
    where e.reversal_of_id=j.id and e.status='POSTED' and e.branch_id is not distinct from j.branch_id;
  if reversal_id is not null and j.status in ('POSTED','REVERSED') then
    return jsonb_build_object('journal_id',j.id,'reversal_journal_id',reversal_id);
  end if;
  if j.status<>'POSTED' then perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','Only a posted journal can be reversed'); end if;
  perform erp.assert_period_open(erp.local_date());
  reversal_id:=erp.reverse_journal(j.id,erp.local_date(),
    'عكس القيد '||j.entry_number||coalesce(' — '||nullif(btrim(p_reason),''),''));
  return jsonb_build_object('journal_id',j.id,'reversal_journal_id',reversal_id);
end $reverse$;
notify pgrst,'reload schema';
