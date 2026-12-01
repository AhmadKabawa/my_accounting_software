-- =====================================================================
-- 02_cat02_seed_and_cleanup.sql   (DEV-03 / B-43)   — v1 بعد المراجعة
-- بيانات اختبار CAT-02. كل السجلات بادئتها T43 (رموز T43_ وslugs t43-) ليسهل التنظيف.
-- الحالة: مكتوب — لم يُنفَّذ. شغّلها على فرع/نسخة اختبار فقط (تُدخل صفوفاً في جداول مرجعية حية).
-- القسم A = seed (قابل لإعادة التشغيل)، القسم B = cleanup (يحذف T43 فقط).
--
-- ما تغيّر عن v0:
--  - brands: on conflict do nothing بلا هدف (للجدول UNIQUE على name وعلى slug معاً).
--  - cleanup: حذف product_variants للمنتجات T43 أولاً، لأن FK product_variants.product_id→products
--    بلا cascade (DATA_MODEL §8) فكان حذف products سيفشل عند وجود متغير.
--  - ملاحظة: audit_logs للصفوف المحذوفة تبقى (append-only، ERP05) — هذا متوقع.
-- =====================================================================

-- ======================= A) SEED =======================
begin;

insert into public.genders(name, code) values
  ('T43 ذكور','T43_MALE'), ('T43 إناث','T43_FEMALE')
on conflict (code) do nothing;

insert into public.size_systems(name, code) values ('T43 نظام مقاسات','T43_SYS')
on conflict (code) do nothing;

insert into public.size_groups(size_system_id, gender_id, name, code)
select (select id from public.size_systems where code='T43_SYS'),
       (select id from public.genders where code='T43_MALE'),
       'T43 مجموعة رجالي', 'T43_SG_M'
on conflict (code) do nothing;

insert into public.size_groups(size_system_id, gender_id, name, code)
select (select id from public.size_systems where code='T43_SYS'),
       (select id from public.genders where code='T43_FEMALE'),
       'T43 مجموعة نسائي', 'T43_SG_F'
on conflict (code) do nothing;

insert into public.sizes(size_group_id, name, code, numeric_value, sort_order)
select sg.id, v.n, sg.code||'_'||v.n, v.o, v.o
from public.size_groups sg
cross join (values ('S',1),('M',2),('L',3)) as v(n,o)
where sg.code in ('T43_SG_M','T43_SG_F')
on conflict (size_group_id, code) do nothing;

insert into public.product_types(name, code) values ('T43 نوع اختبار','T43_TYPE')
on conflict (code) do nothing;

-- افتراضي واحد لكل (نوع، جنس) — يختبر ux_pt_size_groups_one_default
insert into public.product_type_size_groups(product_type_id, size_group_id, gender_id, is_default)
select pt.id, sg.id, sg.gender_id, true
from public.product_types pt, public.size_groups sg
where pt.code='T43_TYPE' and sg.code in ('T43_SG_M','T43_SG_F')
on conflict do nothing;

insert into public.colors(name, code, hex_code) values
  ('T43 أحمر','T43_RED','#FF0000'), ('T43 أسود','T43_BLACK','#000000'), ('T43 أبيض','T43_WHITE','#FFFFFF')
on conflict (code) do nothing;

insert into public.materials(name, code) values ('T43 قطن','T43_COTTON'), ('T43 بوليستر','T43_POLY')
on conflict (code) do nothing;

insert into public.categories(name, slug) values
  ('T43 تصنيف 1','t43-cat-1'), ('T43 تصنيف 2','t43-cat-2')
on conflict (slug) do nothing;

insert into public.brands(name, slug) values ('T43 ماركة','t43-brand')
on conflict do nothing;

-- خصائص: نصية إلزامية، رقمية اختيارية، وخيار من مجموعة خيارات
insert into public.option_sets(name, code, selection_type) values ('T43 مجموعة خيارات','T43_OPTSET','single')
on conflict (code) do nothing;

insert into public.options(option_set_id, name, code, sort_order)
select os.id, v.n, 'T43_OPT_'||v.o, v.o
from public.option_sets os cross join (values ('T43 خيار أ',1),('T43 خيار ب',2)) as v(n,o)
where os.code='T43_OPTSET'
on conflict (option_set_id, code) do nothing;

insert into public.attributes(name, code, data_type, is_required) values
  ('T43 نص إلزامي','T43_ATTR_TEXT','text', true),
  ('T43 رقم اختياري','T43_ATTR_NUM','number', false)
on conflict (code) do nothing;

insert into public.attributes(name, code, data_type, is_required, option_set_id)
select 'T43 خيار','T43_ATTR_OPT','option', false, (select id from public.option_sets where code='T43_OPTSET')
on conflict (code) do nothing;

insert into public.product_type_attributes(product_type_id, attribute_id, is_required, sort_order)
select (select id from public.product_types where code='T43_TYPE'), a.id, a.is_required, row_number() over (order by a.code)
from public.attributes a where a.code like 'T43\_ATTR\_%'
on conflict do nothing;

commit;

-- ======================= B) CLEANUP =======================
-- شغّله منفصلاً عند الحاجة. يحذف سجلات T43 فقط، بترتيب يحترم FK.
-- (ألغِ التعليق عن الكتلة كاملة ثم نفّذها.)
/*
begin;
-- المتغيرات أولاً: FK من product_variants إلى products وproduct_colors وproduct_sizes بلا cascade
delete from public.product_variants
  where product_id in (select id from public.products where slug like 't43-%');
delete from public.products where slug like 't43-%';              -- يحذف باقي أبنائه بالـ cascade
delete from public.product_type_attributes
  where product_type_id in (select id from public.product_types where code like 'T43\_%');
delete from public.attributes where code like 'T43\_%';
delete from public.options where code like 'T43\_%';
delete from public.option_sets where code like 'T43\_%';
delete from public.product_type_size_groups
  where product_type_id in (select id from public.product_types where code like 'T43\_%');
delete from public.product_types where code like 'T43\_%';
delete from public.sizes where size_group_id in (select id from public.size_groups where code like 'T43\_%');
delete from public.size_groups where code like 'T43\_%';
delete from public.size_systems where code like 'T43\_%';
delete from public.genders where code like 'T43\_%';
delete from public.colors where code like 'T43\_%';
delete from public.materials where code like 'T43\_%';
delete from public.categories where slug like 't43-%';
delete from public.brands where slug like 't43-%';
commit;
*/
