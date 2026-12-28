-- PROPOSED ONLY; do not install without explicit owner approval, effective B75 definition check and rollback-only acceptance.
-- Extends the existing INVOKER entry point; no new API and no change to CUSTOMER/SUPPLIER logic.
begin;
do $guard$
declare actual text;
begin
  select prosrc into actual from pg_proc where oid = 'public.save_party_role(bigint,jsonb,text,bigint,jsonb,jsonb)'::regprocedure;
  if btrim(actual) is distinct from btrim($original$
declare
  v_role     text := upper(btrim(coalesce(p_role, '')));
  v_rd       jsonb := coalesce(p_role_data, '{}'::jsonb);
  v_party_id bigint := p_party_id;
  v_role_id  bigint;
  v_old      public.parties%rowtype;
  v_exp      timestamptz;
  v_n        int;
  -- الطرف
  f_code text; f_type text; f_name text; f_phone text; f_wa text; f_email text; f_addr text; f_active boolean;
  -- الزبون
  c_old public.customers%rowtype;
  c_code text; c_limit numeric; c_cur bigint; c_pl bigint; c_active boolean;
  -- المورد
  s_old public.suppliers%rowtype;
  s_code text; s_company text; s_terms bigint; s_cur bigint; s_active boolean;
  v_dec int;
  -- العناوين
  v_i int; v_item jsonb; v_defaults int := 0; v_default_id bigint; v_ids bigint[] := '{}'; v_aid bigint;
  a_label text; a_city text; a_addr text; a_phone text; a_def boolean;
  v_addresses jsonb := '[]'::jsonb;
  v_party_upd timestamptz; v_role_upd timestamptz;
begin
  -- 1) الصلاحية أولاً. parties.manage لكل شيء. purchasing.create يُسمح فقط لدور SUPPLIER لطرف موجود دون تعديل الطرف أو عناوينه.
  if not erp.has_any_permission(array['parties.manage']) then
    if not (v_role = 'SUPPLIER' and p_party_id is not null and p_party is null and p_addresses is null
            and erp.has_any_permission(array['purchasing.create'])) then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك الصلاحية المطلوبة لهذه العملية','parties.manage');
    end if;
  end if;

  -- 2) شكل الحمولة
  if v_role not in ('CUSTOMER','SUPPLIER') then
    perform erp.raise_err('ERP22','INVALID_STATE','الدور يجب أن يكون CUSTOMER أو SUPPLIER','field=p_role');
  end if;
  if p_party is not null then
    perform erp.pr_check_keys(p_party, array['code','party_type','name','phone','whatsapp','email','address','is_active','expected_updated_at'], 'p_party');
  end if;
  perform erp.pr_check_keys(p_role_data,
    case v_role when 'CUSTOMER'
      then array['customer_code','credit_limit','credit_limit_currency_id','default_price_list_id','is_active','expected_updated_at']
      else array['supplier_code','company_name','payment_terms_days','default_currency_id','is_active','expected_updated_at'] end,
    'p_role_data');
  if p_addresses is not null then
    if v_role <> 'CUSTOMER' then
      perform erp.raise_err('ERP22','INVALID_STATE','العناوين لدور الزبون فقط','field=p_addresses');
    end if;
    if jsonb_typeof(p_addresses) <> 'array' then
      perform erp.raise_err('ERP22','INVALID_STATE','العناوين يجب أن تكون مصفوفة','field=p_addresses');
    end if;
    if jsonb_array_length(p_addresses) > 50 then
      perform erp.raise_err('ERP22','INVALID_STATE','عدد العناوين أكبر من 50','field=p_addresses');
    end if;
  end if;
  if p_party_id is null then
    if p_party is null then
      perform erp.raise_err('ERP22','INVALID_STATE','بيانات الطرف مطلوبة عند الإنشاء','field=p_party');
    end if;
    if p_role_id is not null then
      perform erp.raise_err('ERP22','INVALID_STATE','لا يوجد دور لطرف جديد','field=p_role_id');
    end if;
  end if;

  -- 3) تسلسل الكتابة على نفس الطرف، ثم التحقق من وجوده ومرئيته
  if p_party_id is not null then
    perform pg_advisory_xact_lock(hashtextextended('save_party_role:' || p_party_id::text, 0));
    select * into v_old from public.parties where id = p_party_id;
    if not found then
      perform erp.raise_err('ERP22','INVALID_STATE','الطرف غير موجود أو غير مرئي لك','party_id='||p_party_id);
    end if;
  end if;

  -- 4) الطرف
  if p_party is not null then
    if p_party_id is null then
      if not (p_party ? 'name') then perform erp.raise_err('ERP22','INVALID_STATE','اسم الطرف مطلوب','field=name'); end if;
      if not (p_party ? 'party_type') then perform erp.raise_err('ERP22','INVALID_STATE','نوع الطرف مطلوب','field=party_type'); end if;
    end if;
    if p_party ? 'name'       then f_name  := erp.pr_text(p_party,'name',200,false); end if;
    if p_party ? 'party_type' then
      f_type := upper(erp.pr_text(p_party,'party_type',20,false));
      if f_type not in ('PERSON','COMPANY') then
        perform erp.raise_err('ERP22','INVALID_STATE','نوع الطرف PERSON أو COMPANY','field=party_type');
      end if;
    end if;
    f_code  := erp.pr_text(p_party,'code',50,true);
    f_phone := erp.pr_text(p_party,'phone',50,true);
    f_wa    := erp.pr_text(p_party,'whatsapp',50,true);
    f_email := erp.pr_text(p_party,'email',150,true);
    f_addr  := erp.pr_text(p_party,'address',1000,true);
    if p_party ? 'is_active' then
      f_active := erp.pr_bool(p_party,'is_active');
      if f_active is null then perform erp.raise_err('ERP22','INVALID_STATE','is_active لا يقبل null','field=is_active'); end if;
    end if;

    if p_party_id is null then
      insert into public.parties(code, party_type, name, phone, whatsapp, email, address, is_active)
      values (f_code, f_type, f_name, f_phone, f_wa, f_email, f_addr, coalesce(f_active, true))
      returning id into v_party_id;
    else
      v_exp := erp.pr_ts(p_party,'expected_updated_at');
      if v_exp is not null and date_trunc('milliseconds', v_old.updated_at) <> date_trunc('milliseconds', v_exp) then
        perform erp.raise_err('ERP33','PARTY_VERSION_CONFLICT','عُدّل الطرف من جهة أخرى بعد تحميله؛ أعد التحميل قبل الحفظ','party_id='||p_party_id);
      end if;
      update public.parties set
        code      = case when p_party ? 'code'      then f_code  else code end,
        party_type= case when p_party ? 'party_type'then f_type  else party_type end,
        name      = case when p_party ? 'name'      then f_name  else name end,
        phone     = case when p_party ? 'phone'     then f_phone else phone end,
        whatsapp  = case when p_party ? 'whatsapp'  then f_wa    else whatsapp end,
        email     = case when p_party ? 'email'     then f_email else email end,
        address   = case when p_party ? 'address'   then f_addr  else address end,
        is_active = case when p_party ? 'is_active' then f_active else is_active end
      where id = p_party_id;
      get diagnostics v_n = row_count;
      if v_n = 0 then
        perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية تعديل هذا الطرف','parties.manage');
      end if;
    end if;
  end if;

  -- 5) الدور
  if v_role = 'CUSTOMER' then
    select * into c_old from public.customers where party_id = v_party_id;
    if p_role_id is null then
      if found then
        perform erp.raise_err('ERP22','INVALID_STATE','للطرف دور زبون موجود أصلاً','role_exists;role_id='||c_old.id);
      end if;
    else
      if not found or c_old.id <> p_role_id then
        perform erp.raise_err('ERP22','INVALID_STATE','معرّف الدور لا يخص هذا الطرف','field=p_role_id');
      end if;
      v_exp := erp.pr_ts(v_rd,'expected_updated_at');
      if v_exp is not null and date_trunc('milliseconds', c_old.updated_at) <> date_trunc('milliseconds', v_exp) then
        perform erp.raise_err('ERP33','PARTY_VERSION_CONFLICT','عُدّل دور الزبون من جهة أخرى بعد تحميله؛ أعد التحميل قبل الحفظ','role_id='||p_role_id);
      end if;
    end if;
    c_code   := case when v_rd ? 'customer_code'            then erp.pr_text(v_rd,'customer_code',50,true) else c_old.customer_code end;
    c_limit  := case when v_rd ? 'credit_limit'             then erp.pr_num(v_rd,'credit_limit')           else c_old.credit_limit end;
    c_cur    := case when v_rd ? 'credit_limit_currency_id' then erp.pr_int(v_rd,'credit_limit_currency_id',1) else c_old.credit_limit_currency_id end;
    c_pl     := case when v_rd ? 'default_price_list_id'    then erp.pr_int(v_rd,'default_price_list_id',1)   else c_old.default_price_list_id end;
    c_active := case when v_rd ? 'is_active'                then erp.pr_bool(v_rd,'is_active')             else coalesce(c_old.is_active, true) end;
    if c_active is null then perform erp.raise_err('ERP22','INVALID_STATE','is_active لا يقبل null','field=is_active'); end if;
    if c_limit is not null and c_limit < 0 then
      perform erp.raise_err('ERP22','INVALID_STATE','حد الائتمان لا يكون سالباً','field=credit_limit');
    end if;
    if c_limit is not null and c_cur is null then
      perform erp.raise_err('ERP22','INVALID_STATE','عملة حد الائتمان مطلوبة مع حد الائتمان','field=credit_limit_currency_id');
    end if;
    if c_cur is not null then
      select decimal_places into v_dec from public.currencies where id = c_cur and is_active;
      if not found then
        perform erp.raise_err('ERP22','INVALID_STATE','عملة حد الائتمان غير موجودة أو غير فعالة','field=credit_limit_currency_id');
      end if;
      if c_limit is not null and scale(trim_scale(c_limit)) > v_dec then
        perform erp.raise_err('ERP22','INVALID_STATE','دقة حد الائتمان أكبر من منازل العملة','field=credit_limit;decimal_places='||v_dec);
      end if;
    end if;
    if p_role_id is null then
      insert into public.customers(party_id, customer_code, credit_limit, credit_limit_currency_id, default_price_list_id, is_active)
      values (v_party_id, c_code, c_limit, c_cur, c_pl, c_active) returning id into v_role_id;
    else
      update public.customers set customer_code = c_code, credit_limit = c_limit, credit_limit_currency_id = c_cur,
        default_price_list_id = c_pl, is_active = c_active where id = c_old.id;
      get diagnostics v_n = row_count;
      if v_n = 0 then perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية تعديل الزبون','parties.manage'); end if;
      v_role_id := c_old.id;
    end if;
  else
    select * into s_old from public.suppliers where party_id = v_party_id;
    if p_role_id is null then
      if found then
        perform erp.raise_err('ERP22','INVALID_STATE','للطرف دور مورد موجود أصلاً','role_exists;role_id='||s_old.id);
      end if;
    else
      if not found or s_old.id <> p_role_id then
        perform erp.raise_err('ERP22','INVALID_STATE','معرّف الدور لا يخص هذا الطرف','field=p_role_id');
      end if;
      v_exp := erp.pr_ts(v_rd,'expected_updated_at');
      if v_exp is not null and date_trunc('milliseconds', s_old.updated_at) <> date_trunc('milliseconds', v_exp) then
        perform erp.raise_err('ERP33','PARTY_VERSION_CONFLICT','عُدّل دور المورد من جهة أخرى بعد تحميله؛ أعد التحميل قبل الحفظ','role_id='||p_role_id);
      end if;
    end if;
    s_code    := case when v_rd ? 'supplier_code'       then erp.pr_text(v_rd,'supplier_code',50,true)   else s_old.supplier_code end;
    s_company := case when v_rd ? 'company_name'        then erp.pr_text(v_rd,'company_name',200,true)   else s_old.company_name end;
    s_terms   := case when v_rd ? 'payment_terms_days'  then erp.pr_int(v_rd,'payment_terms_days',0)     else coalesce(s_old.payment_terms_days, 0) end;
    s_cur     := case when v_rd ? 'default_currency_id' then erp.pr_int(v_rd,'default_currency_id',1)    else s_old.default_currency_id end;
    s_active  := case when v_rd ? 'is_active'           then erp.pr_bool(v_rd,'is_active')               else coalesce(s_old.is_active, true) end;
    if s_active is null then perform erp.raise_err('ERP22','INVALID_STATE','is_active لا يقبل null','field=is_active'); end if;
    if s_terms is not null and s_terms > 3650 then
      perform erp.raise_err('ERP22','INVALID_STATE','مدة السداد أكبر من 3650 يوماً','field=payment_terms_days');
    end if;
    if s_cur is not null and not exists (select 1 from public.currencies where id = s_cur and is_active) then
      perform erp.raise_err('ERP22','INVALID_STATE','العملة الافتراضية غير موجودة أو غير فعالة','field=default_currency_id');
    end if;
    if p_role_id is null then
      insert into public.suppliers(party_id, supplier_code, company_name, payment_terms_days, default_currency_id, is_active)
      values (v_party_id, s_code, s_company, s_terms, s_cur, s_active) returning id into v_role_id;
    else
      update public.suppliers set supplier_code = s_code, company_name = s_company, payment_terms_days = s_terms,
        default_currency_id = s_cur, is_active = s_active where id = s_old.id;
      get diagnostics v_n = row_count;
      if v_n = 0 then perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية تعديل المورد','purchasing.create'); end if;
      v_role_id := s_old.id;
    end if;
  end if;

  -- 6) العناوين (زبون فقط). لا حذف ضمني بمجرد الغياب. عنوان افتراضي واحد كحد أقصى.
  if p_addresses is not null then
    for v_i in 0 .. jsonb_array_length(p_addresses) - 1 loop
      v_item := p_addresses -> v_i;
      perform erp.pr_check_keys(v_item, array['id','label','city','address','phone','is_default'], 'p_addresses['||v_i||']');
      if jsonb_typeof(v_item) <> 'object' then
        perform erp.raise_err('ERP22','INVALID_STATE','عنصر العنوان يجب أن يكون كائناً','field=p_addresses['||v_i||']');
      end if;
      v_aid := erp.pr_int(v_item,'id',1);
      if v_aid is not null then
        if v_aid = any(v_ids) then
          perform erp.raise_err('ERP22','INVALID_STATE','معرّف عنوان مكرر في الحمولة','field=p_addresses['||v_i||'].id');
        end if;
        v_ids := v_ids || v_aid;
      end if;
      perform erp.pr_text(v_item,'label',50,true);
      perform erp.pr_text(v_item,'city',100,true);
      perform erp.pr_text(v_item,'phone',50,true);
      if v_item ? 'address' then
        perform erp.pr_text(v_item,'address',1000,false);
      elsif v_aid is null then
        perform erp.raise_err('ERP22','INVALID_STATE','نص العنوان مطلوب للعنوان الجديد','field=p_addresses['||v_i||'].address');
      end if;
      if v_item ? 'is_default' then
        a_def := erp.pr_bool(v_item,'is_default');
        if a_def is null then
          perform erp.raise_err('ERP22','INVALID_STATE','is_default لا يقبل null','field=p_addresses['||v_i||'].is_default');
        end if;
        if a_def then v_defaults := v_defaults + 1; v_default_id := v_aid; end if;
      end if;
    end loop;
    if v_defaults > 1 then
      perform erp.raise_err('ERP22','INVALID_STATE','أكثر من عنوان افتراضي واحد في الحمولة','field=p_addresses.is_default');
    end if;
    if v_defaults = 1 then
      update public.customer_addresses set is_default = false
       where customer_id = v_role_id and is_default and (v_default_id is null or id <> v_default_id);
    end if;
    for v_i in 0 .. jsonb_array_length(p_addresses) - 1 loop
      v_item := p_addresses -> v_i;
      v_aid := erp.pr_int(v_item,'id',1);
      a_label := erp.pr_text(v_item,'label',50,true);
      a_city  := erp.pr_text(v_item,'city',100,true);
      a_addr  := erp.pr_text(v_item,'address',1000,false);
      a_phone := erp.pr_text(v_item,'phone',50,true);
      a_def   := erp.pr_bool(v_item,'is_default');
      if v_aid is null then
        insert into public.customer_addresses(customer_id, label, city, address, phone, is_default)
        values (v_role_id, a_label, a_city, a_addr, a_phone, coalesce(a_def, false));
      else
        perform 1 from public.customer_addresses where id = v_aid and customer_id = v_role_id;
        if not found then
          perform erp.raise_err('ERP22','INVALID_STATE','العنوان لا يخص هذا الزبون','address_id='||v_aid);
        end if;
        update public.customer_addresses set
          label      = case when v_item ? 'label'      then a_label else label end,
          city       = case when v_item ? 'city'       then a_city  else city end,
          address    = case when v_item ? 'address'    then a_addr  else address end,
          phone      = case when v_item ? 'phone'      then a_phone else phone end,
          is_default = case when v_item ? 'is_default' then a_def   else is_default end
        where id = v_aid and customer_id = v_role_id;
      end if;
    end loop;
  end if;

  -- 7) الناتج
  if v_role = 'CUSTOMER' then
    select coalesce(jsonb_agg(jsonb_build_object('id', a.id, 'label', a.label, 'city', a.city, 'address', a.address,
                                                 'phone', a.phone, 'is_default', a.is_default) order by a.is_default desc, a.id), '[]'::jsonb)
      into v_addresses from public.customer_addresses a where a.customer_id = v_role_id;
    select updated_at into v_role_upd from public.customers where id = v_role_id;
  else
    select updated_at into v_role_upd from public.suppliers where id = v_role_id;
  end if;
  select updated_at into v_party_upd from public.parties where id = v_party_id;

  return jsonb_build_object('party_id', v_party_id, 'role', v_role, 'role_id', v_role_id,
                            'party_updated_at', v_party_upd, 'role_updated_at', v_role_upd, 'addresses', v_addresses);
end
$original$) then
    raise exception 'Owner role migration: B75 function body changed; review actual deployed definition';
  end if;
  if exists (select 1 from pg_proc where oid='public.save_party_role(bigint,jsonb,text,bigint,jsonb,jsonb)'::regprocedure and prosecdef) then
    raise exception 'Owner role migration: expected SECURITY INVOKER';
  end if;
end
$guard$;
create or replace function public.save_party_role(
  p_party_id   bigint,
  p_party      jsonb,
  p_role       text,
  p_role_id    bigint,
  p_role_data  jsonb,
  p_addresses  jsonb default null
) returns jsonb
language plpgsql
security invoker
set search_path = ''
as $fn$
declare
  v_role     text := upper(btrim(coalesce(p_role, '')));
  v_rd       jsonb := coalesce(p_role_data, '{}'::jsonb);
  v_party_id bigint := p_party_id;
  v_role_id  bigint;
  v_old      public.parties%rowtype;
  v_exp      timestamptz;
  v_n        int;
  -- الطرف
  f_code text; f_type text; f_name text; f_phone text; f_wa text; f_email text; f_addr text; f_active boolean;
  -- الزبون
  c_old public.customers%rowtype;
  c_code text; c_limit numeric; c_cur bigint; c_pl bigint; c_active boolean;
  -- المالك
  o_old public.owners%rowtype;
  o_pct numeric; o_active boolean;
  -- المورد
  s_old public.suppliers%rowtype;
  s_code text; s_company text; s_terms bigint; s_cur bigint; s_active boolean;
  v_dec int;
  -- العناوين
  v_i int; v_item jsonb; v_defaults int := 0; v_default_id bigint; v_ids bigint[] := '{}'; v_aid bigint;
  a_label text; a_city text; a_addr text; a_phone text; a_def boolean;
  v_addresses jsonb := '[]'::jsonb;
  v_party_upd timestamptz; v_role_upd timestamptz;
begin
  -- 1) الصلاحية أولاً. parties.manage لكل شيء. purchasing.create يُسمح فقط لدور SUPPLIER لطرف موجود دون تعديل الطرف أو عناوينه.
  if v_role = 'OWNER' then
    perform erp.require_perm(array['owner.transactions']);
    if p_party is not null then perform erp.require_perm(array['parties.manage']); end if;
  elsif not erp.has_any_permission(array['parties.manage']) then
    if not (v_role = 'SUPPLIER' and p_party_id is not null and p_party is null and p_addresses is null
            and erp.has_any_permission(array['purchasing.create'])) then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك الصلاحية المطلوبة لهذه العملية','parties.manage');
    end if;
  end if;

  -- 2) شكل الحمولة
  if v_role not in ('CUSTOMER','SUPPLIER','OWNER') then
    perform erp.raise_err('ERP22','INVALID_STATE','الدور يجب أن يكون CUSTOMER أو SUPPLIER أو OWNER','field=p_role');
  end if;
  if p_party is not null then
    perform erp.pr_check_keys(p_party, array['code','party_type','name','phone','whatsapp','email','address','is_active','expected_updated_at'], 'p_party');
  end if;
  perform erp.pr_check_keys(p_role_data,
    case v_role when 'CUSTOMER'
      then array['customer_code','credit_limit','credit_limit_currency_id','default_price_list_id','is_active','expected_updated_at']
      when 'OWNER' then array['ownership_percentage','is_active','expected_updated_at']
      else array['supplier_code','company_name','payment_terms_days','default_currency_id','is_active','expected_updated_at'] end,
    'p_role_data');
  if p_addresses is not null then
    if v_role <> 'CUSTOMER' then
      perform erp.raise_err('ERP22','INVALID_STATE','العناوين لدور الزبون فقط','field=p_addresses');
    end if;
    if jsonb_typeof(p_addresses) <> 'array' then
      perform erp.raise_err('ERP22','INVALID_STATE','العناوين يجب أن تكون مصفوفة','field=p_addresses');
    end if;
    if jsonb_array_length(p_addresses) > 50 then
      perform erp.raise_err('ERP22','INVALID_STATE','عدد العناوين أكبر من 50','field=p_addresses');
    end if;
  end if;
  if p_party_id is null then
    if p_party is null then
      perform erp.raise_err('ERP22','INVALID_STATE','بيانات الطرف مطلوبة عند الإنشاء','field=p_party');
    end if;
    if p_role_id is not null then
      perform erp.raise_err('ERP22','INVALID_STATE','لا يوجد دور لطرف جديد','field=p_role_id');
    end if;
  end if;

  -- 3) تسلسل الكتابة على نفس الطرف، ثم التحقق من وجوده ومرئيته
  if p_party_id is not null then
    perform pg_advisory_xact_lock(hashtextextended('save_party_role:' || p_party_id::text, 0));
    select * into v_old from public.parties where id = p_party_id;
    if not found then
      perform erp.raise_err('ERP22','INVALID_STATE','الطرف غير موجود أو غير مرئي لك','party_id='||p_party_id);
    end if;
  end if;

  -- 4) الطرف
  if p_party is not null then
    if p_party_id is null then
      if not (p_party ? 'name') then perform erp.raise_err('ERP22','INVALID_STATE','اسم الطرف مطلوب','field=name'); end if;
      if not (p_party ? 'party_type') then perform erp.raise_err('ERP22','INVALID_STATE','نوع الطرف مطلوب','field=party_type'); end if;
    end if;
    if p_party ? 'name'       then f_name  := erp.pr_text(p_party,'name',200,false); end if;
    if p_party ? 'party_type' then
      f_type := upper(erp.pr_text(p_party,'party_type',20,false));
      if f_type not in ('PERSON','COMPANY') then
        perform erp.raise_err('ERP22','INVALID_STATE','نوع الطرف PERSON أو COMPANY','field=party_type');
      end if;
    end if;
    f_code  := erp.pr_text(p_party,'code',50,true);
    f_phone := erp.pr_text(p_party,'phone',50,true);
    f_wa    := erp.pr_text(p_party,'whatsapp',50,true);
    f_email := erp.pr_text(p_party,'email',150,true);
    f_addr  := erp.pr_text(p_party,'address',1000,true);
    if p_party ? 'is_active' then
      f_active := erp.pr_bool(p_party,'is_active');
      if f_active is null then perform erp.raise_err('ERP22','INVALID_STATE','is_active لا يقبل null','field=is_active'); end if;
    end if;

    if p_party_id is null then
      insert into public.parties(code, party_type, name, phone, whatsapp, email, address, is_active)
      values (f_code, f_type, f_name, f_phone, f_wa, f_email, f_addr, coalesce(f_active, true))
      returning id into v_party_id;
    else
      v_exp := erp.pr_ts(p_party,'expected_updated_at');
      if v_exp is not null and date_trunc('milliseconds', v_old.updated_at) <> date_trunc('milliseconds', v_exp) then
        perform erp.raise_err('ERP33','PARTY_VERSION_CONFLICT','عُدّل الطرف من جهة أخرى بعد تحميله؛ أعد التحميل قبل الحفظ','party_id='||p_party_id);
      end if;
      update public.parties set
        code      = case when p_party ? 'code'      then f_code  else code end,
        party_type= case when p_party ? 'party_type'then f_type  else party_type end,
        name      = case when p_party ? 'name'      then f_name  else name end,
        phone     = case when p_party ? 'phone'     then f_phone else phone end,
        whatsapp  = case when p_party ? 'whatsapp'  then f_wa    else whatsapp end,
        email     = case when p_party ? 'email'     then f_email else email end,
        address   = case when p_party ? 'address'   then f_addr  else address end,
        is_active = case when p_party ? 'is_active' then f_active else is_active end
      where id = p_party_id;
      get diagnostics v_n = row_count;
      if v_n = 0 then
        perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية تعديل هذا الطرف','parties.manage');
      end if;
    end if;
  end if;

  -- 5) الدور
  if v_role = 'CUSTOMER' then
    select * into c_old from public.customers where party_id = v_party_id;
    if p_role_id is null then
      if found then
        perform erp.raise_err('ERP22','INVALID_STATE','للطرف دور زبون موجود أصلاً','role_exists;role_id='||c_old.id);
      end if;
    else
      if not found or c_old.id <> p_role_id then
        perform erp.raise_err('ERP22','INVALID_STATE','معرّف الدور لا يخص هذا الطرف','field=p_role_id');
      end if;
      v_exp := erp.pr_ts(v_rd,'expected_updated_at');
      if v_exp is not null and date_trunc('milliseconds', c_old.updated_at) <> date_trunc('milliseconds', v_exp) then
        perform erp.raise_err('ERP33','PARTY_VERSION_CONFLICT','عُدّل دور الزبون من جهة أخرى بعد تحميله؛ أعد التحميل قبل الحفظ','role_id='||p_role_id);
      end if;
    end if;
    c_code   := case when v_rd ? 'customer_code'            then erp.pr_text(v_rd,'customer_code',50,true) else c_old.customer_code end;
    c_limit  := case when v_rd ? 'credit_limit'             then erp.pr_num(v_rd,'credit_limit')           else c_old.credit_limit end;
    c_cur    := case when v_rd ? 'credit_limit_currency_id' then erp.pr_int(v_rd,'credit_limit_currency_id',1) else c_old.credit_limit_currency_id end;
    c_pl     := case when v_rd ? 'default_price_list_id'    then erp.pr_int(v_rd,'default_price_list_id',1)   else c_old.default_price_list_id end;
    c_active := case when v_rd ? 'is_active'                then erp.pr_bool(v_rd,'is_active')             else coalesce(c_old.is_active, true) end;
    if c_active is null then perform erp.raise_err('ERP22','INVALID_STATE','is_active لا يقبل null','field=is_active'); end if;
    if c_limit is not null and c_limit < 0 then
      perform erp.raise_err('ERP22','INVALID_STATE','حد الائتمان لا يكون سالباً','field=credit_limit');
    end if;
    if c_limit is not null and c_cur is null then
      perform erp.raise_err('ERP22','INVALID_STATE','عملة حد الائتمان مطلوبة مع حد الائتمان','field=credit_limit_currency_id');
    end if;
    if c_cur is not null then
      select decimal_places into v_dec from public.currencies where id = c_cur and is_active;
      if not found then
        perform erp.raise_err('ERP22','INVALID_STATE','عملة حد الائتمان غير موجودة أو غير فعالة','field=credit_limit_currency_id');
      end if;
      if c_limit is not null and scale(trim_scale(c_limit)) > v_dec then
        perform erp.raise_err('ERP22','INVALID_STATE','دقة حد الائتمان أكبر من منازل العملة','field=credit_limit;decimal_places='||v_dec);
      end if;
    end if;
    if p_role_id is null then
      insert into public.customers(party_id, customer_code, credit_limit, credit_limit_currency_id, default_price_list_id, is_active)
      values (v_party_id, c_code, c_limit, c_cur, c_pl, c_active) returning id into v_role_id;
    else
      update public.customers set customer_code = c_code, credit_limit = c_limit, credit_limit_currency_id = c_cur,
        default_price_list_id = c_pl, is_active = c_active where id = c_old.id;
      get diagnostics v_n = row_count;
      if v_n = 0 then perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية تعديل الزبون','parties.manage'); end if;
      v_role_id := c_old.id;
    end if;
  elsif v_role = 'OWNER' then
    select * into o_old from public.owners where party_id = v_party_id for update;
    if p_role_id is null then
      if found then
        perform erp.raise_err('ERP22','INVALID_STATE','للطرف دور مالك موجود أصلاً','role_exists;role_id='||o_old.id);
      end if;
    else
      if not found or o_old.id <> p_role_id then
        perform erp.raise_err('ERP22','INVALID_STATE','معرّف الدور لا يخص هذا الطرف','field=p_role_id');
      end if;
      v_exp := erp.pr_ts(v_rd,'expected_updated_at');
      if v_exp is null or o_old.updated_at is distinct from v_exp then
        perform erp.raise_err('ERP33','PARTY_VERSION_CONFLICT','أعد تحميل دور المالك قبل الحفظ','role_id='||p_role_id);
      end if;
    end if;
    o_pct := case when v_rd ? 'ownership_percentage' then erp.pr_num(v_rd,'ownership_percentage') else o_old.ownership_percentage end;
    o_active := case when v_rd ? 'is_active' then erp.pr_bool(v_rd,'is_active') else coalesce(o_old.is_active,true) end;
    if o_active is null then perform erp.raise_err('ERP22','INVALID_STATE','is_active لا يقبل null','field=is_active'); end if;
    if o_pct is not null and (o_pct < 0 or o_pct > 100 or scale(trim_scale(o_pct)) > 4) then
      perform erp.raise_err('ERP22','INVALID_STATE','نسبة الملكية يجب أن تكون من 0 إلى 100 وبأربع منازل كحد أقصى','field=ownership_percentage');
    end if;
    if p_role_id is null then
      insert into public.owners(party_id,ownership_percentage,is_active)
      values(v_party_id,o_pct,o_active) returning id into v_role_id;
    else
      update public.owners set ownership_percentage=o_pct,is_active=o_active where id=o_old.id;
      get diagnostics v_n = row_count;
      if v_n <> 1 then perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية تعديل المالك','owner.transactions'); end if;
      v_role_id := o_old.id;
    end if;
  else
    select * into s_old from public.suppliers where party_id = v_party_id;
    if p_role_id is null then
      if found then
        perform erp.raise_err('ERP22','INVALID_STATE','للطرف دور مورد موجود أصلاً','role_exists;role_id='||s_old.id);
      end if;
    else
      if not found or s_old.id <> p_role_id then
        perform erp.raise_err('ERP22','INVALID_STATE','معرّف الدور لا يخص هذا الطرف','field=p_role_id');
      end if;
      v_exp := erp.pr_ts(v_rd,'expected_updated_at');
      if v_exp is not null and date_trunc('milliseconds', s_old.updated_at) <> date_trunc('milliseconds', v_exp) then
        perform erp.raise_err('ERP33','PARTY_VERSION_CONFLICT','عُدّل دور المورد من جهة أخرى بعد تحميله؛ أعد التحميل قبل الحفظ','role_id='||p_role_id);
      end if;
    end if;
    s_code    := case when v_rd ? 'supplier_code'       then erp.pr_text(v_rd,'supplier_code',50,true)   else s_old.supplier_code end;
    s_company := case when v_rd ? 'company_name'        then erp.pr_text(v_rd,'company_name',200,true)   else s_old.company_name end;
    s_terms   := case when v_rd ? 'payment_terms_days'  then erp.pr_int(v_rd,'payment_terms_days',0)     else coalesce(s_old.payment_terms_days, 0) end;
    s_cur     := case when v_rd ? 'default_currency_id' then erp.pr_int(v_rd,'default_currency_id',1)    else s_old.default_currency_id end;
    s_active  := case when v_rd ? 'is_active'           then erp.pr_bool(v_rd,'is_active')               else coalesce(s_old.is_active, true) end;
    if s_active is null then perform erp.raise_err('ERP22','INVALID_STATE','is_active لا يقبل null','field=is_active'); end if;
    if s_terms is not null and s_terms > 3650 then
      perform erp.raise_err('ERP22','INVALID_STATE','مدة السداد أكبر من 3650 يوماً','field=payment_terms_days');
    end if;
    if s_cur is not null and not exists (select 1 from public.currencies where id = s_cur and is_active) then
      perform erp.raise_err('ERP22','INVALID_STATE','العملة الافتراضية غير موجودة أو غير فعالة','field=default_currency_id');
    end if;
    if p_role_id is null then
      insert into public.suppliers(party_id, supplier_code, company_name, payment_terms_days, default_currency_id, is_active)
      values (v_party_id, s_code, s_company, s_terms, s_cur, s_active) returning id into v_role_id;
    else
      update public.suppliers set supplier_code = s_code, company_name = s_company, payment_terms_days = s_terms,
        default_currency_id = s_cur, is_active = s_active where id = s_old.id;
      get diagnostics v_n = row_count;
      if v_n = 0 then perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية تعديل المورد','purchasing.create'); end if;
      v_role_id := s_old.id;
    end if;
  end if;

  -- 6) العناوين (زبون فقط). لا حذف ضمني بمجرد الغياب. عنوان افتراضي واحد كحد أقصى.
  if p_addresses is not null then
    for v_i in 0 .. jsonb_array_length(p_addresses) - 1 loop
      v_item := p_addresses -> v_i;
      perform erp.pr_check_keys(v_item, array['id','label','city','address','phone','is_default'], 'p_addresses['||v_i||']');
      if jsonb_typeof(v_item) <> 'object' then
        perform erp.raise_err('ERP22','INVALID_STATE','عنصر العنوان يجب أن يكون كائناً','field=p_addresses['||v_i||']');
      end if;
      v_aid := erp.pr_int(v_item,'id',1);
      if v_aid is not null then
        if v_aid = any(v_ids) then
          perform erp.raise_err('ERP22','INVALID_STATE','معرّف عنوان مكرر في الحمولة','field=p_addresses['||v_i||'].id');
        end if;
        v_ids := v_ids || v_aid;
      end if;
      perform erp.pr_text(v_item,'label',50,true);
      perform erp.pr_text(v_item,'city',100,true);
      perform erp.pr_text(v_item,'phone',50,true);
      if v_item ? 'address' then
        perform erp.pr_text(v_item,'address',1000,false);
      elsif v_aid is null then
        perform erp.raise_err('ERP22','INVALID_STATE','نص العنوان مطلوب للعنوان الجديد','field=p_addresses['||v_i||'].address');
      end if;
      if v_item ? 'is_default' then
        a_def := erp.pr_bool(v_item,'is_default');
        if a_def is null then
          perform erp.raise_err('ERP22','INVALID_STATE','is_default لا يقبل null','field=p_addresses['||v_i||'].is_default');
        end if;
        if a_def then v_defaults := v_defaults + 1; v_default_id := v_aid; end if;
      end if;
    end loop;
    if v_defaults > 1 then
      perform erp.raise_err('ERP22','INVALID_STATE','أكثر من عنوان افتراضي واحد في الحمولة','field=p_addresses.is_default');
    end if;
    if v_defaults = 1 then
      update public.customer_addresses set is_default = false
       where customer_id = v_role_id and is_default and (v_default_id is null or id <> v_default_id);
    end if;
    for v_i in 0 .. jsonb_array_length(p_addresses) - 1 loop
      v_item := p_addresses -> v_i;
      v_aid := erp.pr_int(v_item,'id',1);
      a_label := erp.pr_text(v_item,'label',50,true);
      a_city  := erp.pr_text(v_item,'city',100,true);
      a_addr  := erp.pr_text(v_item,'address',1000,false);
      a_phone := erp.pr_text(v_item,'phone',50,true);
      a_def   := erp.pr_bool(v_item,'is_default');
      if v_aid is null then
        insert into public.customer_addresses(customer_id, label, city, address, phone, is_default)
        values (v_role_id, a_label, a_city, a_addr, a_phone, coalesce(a_def, false));
      else
        perform 1 from public.customer_addresses where id = v_aid and customer_id = v_role_id;
        if not found then
          perform erp.raise_err('ERP22','INVALID_STATE','العنوان لا يخص هذا الزبون','address_id='||v_aid);
        end if;
        update public.customer_addresses set
          label      = case when v_item ? 'label'      then a_label else label end,
          city       = case when v_item ? 'city'       then a_city  else city end,
          address    = case when v_item ? 'address'    then a_addr  else address end,
          phone      = case when v_item ? 'phone'      then a_phone else phone end,
          is_default = case when v_item ? 'is_default' then a_def   else is_default end
        where id = v_aid and customer_id = v_role_id;
      end if;
    end loop;
  end if;

  -- 7) الناتج
  if v_role = 'CUSTOMER' then
    select coalesce(jsonb_agg(jsonb_build_object('id', a.id, 'label', a.label, 'city', a.city, 'address', a.address,
                                                 'phone', a.phone, 'is_default', a.is_default) order by a.is_default desc, a.id), '[]'::jsonb)
      into v_addresses from public.customer_addresses a where a.customer_id = v_role_id;
    select updated_at into v_role_upd from public.customers where id = v_role_id;
  elsif v_role = 'OWNER' then
    select updated_at into v_role_upd from public.owners where id = v_role_id;
  else
    select updated_at into v_role_upd from public.suppliers where id = v_role_id;
  end if;
  select updated_at into v_party_upd from public.parties where id = v_party_id;

  return jsonb_build_object('party_id', v_party_id, 'role', v_role, 'role_id', v_role_id,
                            'party_updated_at', v_party_upd, 'role_updated_at', v_role_upd, 'addresses', v_addresses);
end
$fn$;

comment on function public.save_party_role(bigint,jsonb,text,bigint,jsonb,jsonb) is
  'B75 + OWNER: OWNER requires owner.transactions; party changes additionally parties.manage; owner percentage is optional and role edits require exact expected_updated_at. SECURITY INVOKER; RLS retained; CUSTOMER/SUPPLIER paths unchanged.';
commit;
