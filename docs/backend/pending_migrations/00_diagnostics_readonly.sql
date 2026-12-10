-- =====================================================================
-- 00_diagnostics_readonly.sql  (v1 بعد المراجعة) — قراءة فقط، لا يغيّر شيئاً
-- المشروع: mgtkjmkaydqrugvhplci
-- نفّذ كل استعلام على حدة في SQL Editor وأرسل لي النتائج (نص أو لقطة).
-- الهدف: حسم نقاط لا يمكن حسمها من DATA_MODEL قبل تطبيق أي migration.
--
-- تغييرات v1 عن v0:
--   D2: أضيفت product_colors/product_sizes/product_categories/product_size_groups.
--   D3: أضيفت erp.set_updated_at (للتأكد أنها تضبط updated_at = now() وهو أساس ERP30).
--   D11 (جديد): صلاحيات authenticated على schema erp ودالتي require_perm/raise_err،
--       لأن save_product_definition هي SECURITY INVOKER وتستدعيهما بدور المستدعي.
-- =====================================================================

-- D1: حراس حذف أهداف الخصم.
-- يكشف (أ) هل وسيطا 'product' و'variant' معكوسان بين products وproduct_variants؟
--      (DATA_MODEL §8 يذكر 'variant' على products و'product' على product_variants).
--      (ب) هل يوجد حارس على brands فعلاً؟ (DATA_MODEL §8/§15 يقول نعم، وB-34 ما زال مفتوحاً)
select c.relname as table_name, t.tgname, pg_get_triggerdef(t.oid) as def
from pg_trigger t
join pg_class c on c.oid = t.tgrelid
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and not t.tgisinternal
  and t.tgname ilike '%discount_target%'
order by 1, 2;

-- D2: توقيت triggers النسب (صفّي/جملة، قابل للتأجيل أم لا).
-- يحدد استراتيجية الاستبدال داخل save_product_definition (انظر 01).
-- المطلوب رؤيته: FOR EACH ROW/STATEMENT، AFTER، وهل CONSTRAINT trigger مؤجَّل.
select c.relname, t.tgname, t.tgdeferrable, t.tginitdeferred,
       pg_get_triggerdef(t.oid) as def
from pg_trigger t
join pg_class c on c.oid = t.tgrelid
where not t.tgisinternal
  and c.relname in ('product_color_components','product_colors','product_materials',
                    'product_variants','products','product_categories',
                    'product_size_groups','product_sizes',
                    'product_attribute_values','product_option_values')
order by 1, 2;

-- D3: نصوص الدوال التي يعتمد عليها B-39 وB-42 وB-46 وعقد 01.
select n.nspname, p.proname,
       pg_get_function_identity_arguments(p.oid) as args,
       p.prosecdef as security_definer,
       pg_get_functiondef(p.oid) as def
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where p.proname in (
  'validate_image_path','attach_product_image','attach_color_image',
  'delete_product_image','delete_color_image',
  'trg_check_color_components','check_materials_total','trg_pv_variant_key',
  'product_publish_guard','product_attribute_value_guard',
  'product_option_value_guard','trg_block_delete_discount_target_ref',
  'trg_guard_discount_target_ref','trg_categories_no_cycle',
  'raise_err','require_perm','compute_variant_key','product_missing_required',
  'set_updated_at')
order by 2, 1;

-- D4: قابلية NULL لأعمدة المتغيرات (V16: هل unit_id إلزامي؟) وأعمدة products.
-- (DATA_MODEL §8 يعرض product_variants.unit_id بلا ! أي nullable — يُؤكَّد هنا.)
select table_name, column_name, is_nullable, column_default
from information_schema.columns
where table_schema = 'public'
  and ((table_name = 'product_variants'
        and column_name in ('unit_id','size_id','product_color_id','variant_key'))
    or (table_name = 'products'
        and column_name in ('slug','status','updated_at')))
order by 1, 2;

-- D5: قيود products (B-45: هل يوجد CHECK/UNIQUE مخفي على slug؟).
select conname, contype, pg_get_constraintdef(oid) as def
from pg_constraint where conrelid = 'public.products'::regclass order by 1;

-- D6: أكواد الأخطاء الحالية (B-46) — يجب أن تظهر ERP16/22/27/28/29 ولا يوجد ERP30.
select code, key, description_ar from public.error_codes
where code in ('ERP16','ERP22','ERP27','ERP28','ERP29','ERP30') order by code;

-- D7: سياسات Storage الحالية (B-39 وB-25 وB-32).
select policyname, cmd, qual, with_check
from pg_policies where schemaname = 'storage' and tablename = 'objects' order by 1;

-- D8: خط أساس البيانات قبل الـ seed (B-43).
select
  (select count(*) from public.products)                 as products,
  (select count(*) from public.product_variants)         as variants,
  (select count(*) from public.attributes)               as attributes,
  (select count(*) from public.product_type_attributes)  as type_attrs,
  (select count(*) from public.product_types)            as product_types,
  (select count(*) from public.genders)                  as genders,
  (select count(*) from public.size_groups)              as size_groups,
  (select count(*) from public.colors)                   as colors,
  (select count(*) from public.categories)               as categories,
  (select count(*) from public.discount_targets)         as discount_targets,
  (select count(*) from auth.users)                      as auth_users;

-- D9: تصنيف أولي لدوال SECURITY DEFINER (B-37/B-48). heuristic فقط، لا يغني عن مراجعة يدوية.
-- checks_perm=false و uses_uid=false  => أولوية المراجعة القصوى.
select p.proname,
       pg_get_function_identity_arguments(p.oid) as args,
       (pg_get_functiondef(p.oid) ~* 'require_perm|has_permission|has_any_permission|is_super_admin|require_branch|require_warehouse') as checks_perm,
       (pg_get_functiondef(p.oid) ~* 'auth\.uid\(\)') as uses_uid,
       has_function_privilege('authenticated', p.oid, 'execute') as auth_exec,
       has_function_privilege('anon', p.oid, 'execute')          as anon_exec
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public' and p.prosecdef
order by checks_perm, uses_uid, 1;

-- D10: خيارات الـ Views الأربعة (security_invoker/barrier).
select c.relname, c.reloptions
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relname in ('v_purchase_items_costs','v_sale_items_costs',
                    'v_stock_movements_costs','v_transfer_costs');

-- D11 (جديد): هل يستطيع authenticated استدعاء مساعدات erp التي يعتمد عليها 01؟
-- المتوقع: الثلاثة true. إن كانت أي منها false فلن تعمل save_product_definition (SECURITY INVOKER).
select
  has_schema_privilege('authenticated', 'erp', 'usage')                                   as erp_usage,
  has_function_privilege('authenticated', 'erp.require_perm(text[])', 'execute')          as require_perm_exec,
  has_function_privilege('authenticated', 'erp.raise_err(text,text,text,text)', 'execute') as raise_err_exec;

-- D12 (جديد): هل الدالة موجودة مسبقاً (لتفادي الكتابة فوق نسخة غير معروفة)؟ المتوقع: صفر صفوف.
select p.proname, pg_get_function_identity_arguments(p.oid) as args
from pg_proc p join pg_namespace n on n.oid = p.pronamespace
where (n.nspname = 'public' and p.proname = 'save_product_definition')
   or (n.nspname = 'erp' and p.proname in ('sync_product_links','jsonb_ids'));


-- D13 (CAT-02 attribute type ownership): read-only preflight for migration 04.
-- Confirms the expected relationship columns, existing trigger definitions,
-- and any already-stored values that do not belong to the product's current type.
select table_name, column_name, data_type, is_nullable
from information_schema.columns
where table_schema = 'public'
  and (
    (table_name = 'product_type_attributes'
      and column_name in ('product_type_id', 'attribute_id'))
    or
    (table_name = 'product_attribute_values'
      and column_name in ('product_id', 'attribute_id'))
    or
    (table_name = 'products' and column_name in ('id', 'product_type_id'))
  )
order by table_name, ordinal_position;

select t.tgname, pg_get_triggerdef(t.oid) as definition
from pg_trigger t
join pg_class c on c.oid = t.tgrelid
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relname in ('product_attribute_values', 'products')
  and not t.tgisinternal
order by t.tgname;

select count(*) as invalid_attribute_type_rows
from public.product_attribute_values pav
join public.products p on p.id = pav.product_id
where not exists (
  select 1
  from public.product_type_attributes pta
  where pta.product_type_id = p.product_type_id
    and pta.attribute_id = pav.attribute_id
);


-- D14 (read-only): verify descriptive primary uniqueness and material-total enforcement.
select tablename, indexname, indexdef
from pg_indexes
where schemaname = 'public'
  and tablename in ('product_fabrics', 'product_materials')
order by tablename, indexname;

select c.relname as table_name, t.tgname, pg_get_triggerdef(t.oid) as definition,
       p.proname as trigger_function
from pg_trigger t
join pg_class c on c.oid = t.tgrelid
join pg_proc p on p.oid = t.tgfoid
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relname in ('product_fabrics', 'product_materials')
  and not t.tgisinternal
order by c.relname, t.tgname;
