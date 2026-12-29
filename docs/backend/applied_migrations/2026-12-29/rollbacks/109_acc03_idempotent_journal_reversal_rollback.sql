CREATE OR REPLACE FUNCTION public.reverse_journal_entry(p_journal_id bigint, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare j public.journal_entries; v_rj bigint;
begin
  select * into j from public.journal_entries where id = p_journal_id for update;
  if j.id is null then perform erp.raise_err('ERP22','INVALID_STATE','القيد غير موجود'); end if;
  perform erp.require_perm(array['accounting.post']);
  if j.branch_id is not null then perform erp.require_branch(j.branch_id); end if;
  if j.status <> 'POSTED' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يُعكس إلا قيد مُرحَّل (حالته %s)', j.status));
  end if;
  if j.reversal_of_id is not null then perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','القيد العكسي لا يُعكس'); end if;
  if j.source_id is not null then
    perform erp.raise_err('ERP22','INVALID_STATE','هذا القيد مرتبط بمستند؛ اعكس المستند بدالة العكس الخاصة به',
      format('source=%s:%s', j.source_type, j.source_id));
  end if;
  perform erp.assert_period_open(erp.local_date());
  v_rj := erp.reverse_journal(j.id, erp.local_date(),
            'عكس القيد ' || j.entry_number || coalesce(' — ' || nullif(btrim(p_reason), ''), ''));
  return jsonb_build_object('journal_id', j.id, 'reversal_journal_id', v_rj);
end $function$;
notify pgrst,'reload schema';
