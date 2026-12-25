do $preflight$
begin
  if md5(pg_get_functiondef('erp.get_setting(text,bigint,uuid)'::regprocedure)) <> '3712cdf4066204533c42d508a5306fa8' then raise exception 'FX-58 preflight: get_setting changed'; end if;
  if md5(pg_get_functiondef('public.post_money_transfer(bigint)'::regprocedure)) <> '3be45a32cc4b41c6ee104f0a1c0485a1' then raise exception 'FX-58 preflight: post_money_transfer changed'; end if;
  if md5(pg_get_functiondef('erp.resolve_purchase_rate(bigint,numeric,timestamp with time zone,text,bigint,uuid)'::regprocedure)) <> 'a34bd87f1e1cded487cd7c836b07ac32' then raise exception 'FX-58 preflight: resolve_purchase_rate changed'; end if;
  if to_regprocedure('erp.is_policy_setting_key(text)') is not null then raise exception 'FX-58 preflight: helper exists'; end if;
  if (select count(*) from pg_policies where schemaname='public' and tablename='settings' and policyname in ('p_read','p_insert','p_update','p_delete'))<>4 then raise exception 'FX-58 preflight: settings policies changed'; end if;
end
$preflight$;
create function erp.is_policy_setting_key(p_key text) returns boolean
language sql immutable parallel safe set search_path to ''
as $function$
 select upper(coalesce(p_key,'')) ~ '(^FX_|^TIMEZONE$|^COST_METHOD$|DISCOUNT|MARGIN|ALLOW|POLICY|LIMIT|CAP|THRESHOLD|^REQUIRE_)'
$function$;
revoke all on function erp.is_policy_setting_key(text) from public;
revoke all on function erp.is_policy_setting_key(text) from anon;
grant execute on function erp.is_policy_setting_key(text) to authenticated,service_role;

create or replace function erp.get_setting(p_key text,p_branch bigint default null,p_user uuid default null)
returns text language sql stable security definer set search_path to ''
as $function$
 select s.value_text
 from public.settings s
 where s.setting_key=p_key
 and (
   (erp.is_policy_setting_key(p_key) and
     (s.scope_type='GLOBAL' or (s.scope_type='BRANCH' and s.branch_id=p_branch)))
   or
   (not erp.is_policy_setting_key(p_key) and
     (s.scope_type='GLOBAL'
       or (s.scope_type='BRANCH' and s.branch_id=p_branch)
       or (s.scope_type='USER' and s.user_id=coalesce(p_user,auth.uid()))))
 )
 order by case when erp.is_policy_setting_key(p_key)
   then case s.scope_type when 'BRANCH' then 1 when 'GLOBAL' then 2 else 3 end
   else case s.scope_type when 'USER' then 1 when 'BRANCH' then 2 else 3 end end
 limit 1;
$function$;

drop policy p_read on public.settings;
drop policy p_insert on public.settings;
drop policy p_update on public.settings;
drop policy p_delete on public.settings;
create policy p_read on public.settings for select to authenticated using (
 scope_type='GLOBAL'
 or (scope_type='BRANCH' and erp.can_access_branch(branch_id))
 or (scope_type='USER' and user_id=(select auth.uid()) and not erp.is_policy_setting_key(setting_key))
 or erp.has_permission('settings.manage')
);
create policy p_insert on public.settings for insert to authenticated with check (
 not (scope_type='USER' and erp.is_policy_setting_key(setting_key))
 and (erp.has_permission('settings.manage')
   or (scope_type='USER' and user_id=(select auth.uid()) and not erp.is_policy_setting_key(setting_key)))
);
create policy p_update on public.settings for update to authenticated
using (erp.has_permission('settings.manage')
  or (scope_type='USER' and user_id=(select auth.uid()) and not erp.is_policy_setting_key(setting_key)))
with check (
 not (scope_type='USER' and erp.is_policy_setting_key(setting_key))
 and (erp.has_permission('settings.manage')
   or (scope_type='USER' and user_id=(select auth.uid()) and not erp.is_policy_setting_key(setting_key)))
);
create policy p_delete on public.settings for delete to authenticated using (
 erp.has_permission('settings.manage')
 or (scope_type='USER' and user_id=(select auth.uid()) and not erp.is_policy_setting_key(setting_key))
);

create or replace function erp.resolve_purchase_rate(
 p_currency bigint,p_given numeric,p_at timestamptz,p_reason text,
 p_branch bigint default null,p_user uuid default null
) returns numeric language plpgsql stable security definer set search_path to ''
as $function$
declare v_expected numeric; v_limit numeric;
begin
 v_expected:=erp.resolve_rate(p_currency,null,p_at);
 if p_currency=erp.base_currency_id() then
   if p_given is not null and round(p_given,8)<>1 then
     perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
       'عملة الأساس لا تقبل سعر صرف يدوياً؛ يجب أن يساوي السعر 1');
   end if;
   return 1;
 end if;
 if p_given is null or round(p_given,8)=round(v_expected,8) then return v_expected; end if;
 if p_given<=0 then perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','سعر الصرف اليدوي يجب أن يكون موجباً'); end if;
 if not erp.has_any_permission(array['fx.rate.manual']) then
   perform erp.raise_err('ERP16','PERMISSION_DENIED','تعديل سعر الصرف يتطلب صلاحية fx.rate.manual','fx.rate.manual');
 end if;
 if nullif(btrim(p_reason),'') is null then perform erp.raise_err('ERP22','INVALID_STATE','سبب تعديل سعر الصرف اليدوي مطلوب'); end if;
 v_limit:=erp.fx_max_deviation_percent(p_branch,p_user);
 if abs(p_given-v_expected)*100/v_expected>v_limit then
   perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
     format('انحراف السعر اليدوي يتجاوز الحد المسموح (%s%%)',v_limit),
     format('expected=%s;given=%s;max_deviation_percent=%s',v_expected,p_given,v_limit));
 end if;
 return p_given;
end
$function$;

create or replace function public.post_money_transfer(p_transfer_id bigint)
returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare
 t public.money_transfers; fa_from public.financial_accounts; fa_to public.financial_accounts;
 v_base bigint:=erp.base_currency_id(); v_rate_from numeric; v_rate_to numeric;
 v_base_from numeric; v_base_to numeric; v_diff numeric; v_lines jsonb; v_jid bigint; v_branch bigint;
begin
 select * into t from public.money_transfers where id=p_transfer_id for update;
 if t.id is null then perform erp.raise_err('ERP22','INVALID_STATE','التحويل المالي غير موجود'); end if;
 perform erp.require_perm(array['finance.manage']);
 if t.status<>'DRAFT' then perform erp.raise_err('ERP02','DOC_BAD_TRANSITION',format('لا يمكن ترحيل تحويل مالي حالته %s',t.status)); end if;
 select * into fa_from from public.financial_accounts where id=t.from_account_id;
 select * into fa_to from public.financial_accounts where id=t.to_account_id;
 if fa_from.id is null or fa_to.id is null or not fa_from.is_active or not fa_to.is_active then
   perform erp.raise_err('ERP20','ACCOUNT_TYPE_INVALID','أحد الحسابين المالّيين غير موجود أو غير فعّال');
 end if;
 if fa_from.gl_account_id is null or fa_to.gl_account_id is null then
   perform erp.raise_err('ERP22','INVALID_STATE','أحد الحسابين الماليين غير مرتبط بحساب محاسبي');
 end if;
 if fa_from.branch_id is not null then perform erp.require_branch(fa_from.branch_id); end if;
 if fa_to.branch_id is not null then perform erp.require_branch(fa_to.branch_id); end if;
 v_branch:=coalesce(fa_from.branch_id,fa_to.branch_id);
 if t.from_amount<=0 or t.to_amount<=0 then perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','مبلغا التحويل يجب أن يكونا أكبر من صفر'); end if;
 if fa_from.currency_id<>fa_to.currency_id then
   if t.exchange_rate is null or t.exchange_rate<=0
      or round(t.exchange_rate,8)<>round(t.to_amount/t.from_amount,8) then
     perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','سعر الصرف المشتق لا يطابق نسبة المبلغين المدخلين',
       format('from=%s;to=%s;rate=%s;derived=%s',t.from_amount,t.to_amount,t.exchange_rate,t.to_amount/t.from_amount));
   end if;
 elsif t.from_amount<>t.to_amount then
   perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','الحسابان بنفس العملة: يجب تساوي المبلغين');
 end if;
 perform erp.assert_period_open(erp.local_date(t.transfer_date));
 v_rate_from:=erp.resolve_rate(fa_from.currency_id,null,t.transfer_date);
 v_rate_to:=erp.resolve_rate(fa_to.currency_id,null,t.transfer_date);
 v_base_from:=round(t.from_amount*v_rate_from,4);
 v_base_to:=round(t.to_amount*v_rate_to,4);
 v_diff:=v_base_to-v_base_from;
 perform erp.sys_begin();
 insert into public.financial_transactions(financial_account_id,transaction_type,direction,amount,currency_id,
   source_money_transfer_id,reference_type,reference_id,transaction_date,notes)
 values
   (fa_from.id,'TRANSFER','OUT',t.from_amount,fa_from.currency_id,t.id,'MONEY_TRANSFER',t.id,t.transfer_date,t.notes),
   (fa_to.id,'TRANSFER','IN',t.to_amount,fa_to.currency_id,t.id,'MONEY_TRANSFER',t.id,t.transfer_date,t.notes);
 v_lines:=jsonb_build_array(
   erp.jl_line(fa_to.gl_account_id,null,fa_to.currency_id,v_rate_to,t.to_amount,false,v_base_to,'تحويل وارد'),
   erp.jl_line(fa_from.gl_account_id,null,fa_from.currency_id,v_rate_from,t.from_amount,true,v_base_from,'تحويل صادر'));
 if v_diff>0 then
   v_lines:=v_lines||erp.jl_line(erp.gl('FX_GAIN',v_branch),null,v_base,1,v_diff,true,v_diff,'أرباح فروق العملة');
 elsif v_diff<0 then
   v_lines:=v_lines||erp.jl_line(erp.gl('FX_LOSS',v_branch),null,v_base,1,-v_diff,false,-v_diff,'خسائر فروق العملة');
 end if;
 v_jid:=erp.post_journal(erp.local_date(t.transfer_date),v_branch,'تحويل مالي #'||t.id,'MONEY_TRANSFER',t.id,v_lines);
 update public.money_transfers set status='POSTED' where id=t.id;
 return jsonb_build_object('transfer_id',t.id,'from_amount',t.from_amount,'to_amount',t.to_amount,
   'fx_difference_base',round(v_diff,4),'journal_id',v_jid);
end
$function$;
notify pgrst,'reload schema';