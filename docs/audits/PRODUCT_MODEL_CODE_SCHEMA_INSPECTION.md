# فحص مخطط رمز الموديل — قراءة فقط

الحالة: **لم يُتحقّق**. لا تتوفر في جلسة العمل الحالية جلسة SQL موثوقة للمشروع النشط، لذلك لم تُنفّذ أي قراءة مباشرة من Supabase ولم تُعدّل أي بيانات.

هذا الملف يقدّم استعلامات فحص فقط. شغّلها في SQL Editor على المشروع النشط قبل اعتماد migration. لا تشغّل أي DDL من هذا الملف.

## 1. تحديد جدول/عمود رمز الموديل الفعلي

```sql
select
  n.nspname as schema_name,
  c.relname as table_name,
  a.attname as column_name,
  format_type(a.atttypid, a.atttypmod) as data_type,
  a.attnotnull as not_null,
  pg_get_expr(d.adbin, d.adrelid) as default_expression
from pg_attribute a
join pg_class c on c.oid = a.attrelid
join pg_namespace n on n.oid = c.relnamespace
left join pg_attrdef d on d.adrelid = c.oid and d.adnum = a.attnum
where n.nspname = 'public'
  and c.relkind in ('r', 'p')
  and a.attnum > 0
  and not a.attisdropped
  and (
    a.attname ilike '%sku%'
    or a.attname ilike '%model%'
    or a.attname ilike '%code%'
  )
order by c.relname, a.attnum;
```

## 2. الفهارس والقيود على جدول المنتجات

بعد تأكيد اسم الجدول والعمود من الاستعلام الأول، راجع كل الفهارس والقيود على الجدول قبل إضافة أي فهرس جديد.

```sql
select
  i.relname as index_name,
  pg_get_indexdef(ix.indexrelid) as index_definition
from pg_index ix
join pg_class t on t.oid = ix.indrelid
join pg_class i on i.oid = ix.indexrelid
join pg_namespace n on n.oid = t.relnamespace
where n.nspname = 'public'
  and t.relname = 'products'
order by i.relname;

select
  con.conname,
  con.contype,
  pg_get_constraintdef(con.oid, true) as definition
from pg_constraint con
join pg_class t on t.oid = con.conrelid
join pg_namespace n on n.oid = t.relnamespace
where n.nspname = 'public'
  and t.relname = 'products'
order by con.conname;
```

## 3. Triggers على جدول المنتجات

```sql
select
  tr.tgname,
  pg_get_triggerdef(tr.oid, true) as trigger_definition,
  pn.nspname as function_schema,
  p.proname as function_name,
  pg_get_functiondef(p.oid) as function_definition
from pg_trigger tr
join pg_class t on t.oid = tr.tgrelid
join pg_namespace tn on tn.oid = t.relnamespace
join pg_proc p on p.oid = tr.tgfoid
join pg_namespace pn on pn.oid = p.pronamespace
where not tr.tgisinternal
  and tn.nspname = 'public'
  and t.relname = 'products'
order by tr.tgname;
```

## 4. فحص القيم الفارغة والتكرارات

بعد تحديد اسم العمود الفعلي في الخطوة 1 (قد يكون `sku` أو اسماً آخر)، استبدل `<confirmed_column>` باسمه حرفياً. لا تنفّذ الاستعلام قبل التأكد من الاسم.

```sql
select
  count(*) filter (where <confirmed_column> = '') as empty_string_count,
  count(*) filter (where <confirmed_column> is null) as null_count,
  count(*) filter (where nullif(btrim(<confirmed_column>), '') is not null) as populated_count
from public.products;

select
  <confirmed_column> as model_code,
  count(*) as occurrences
from public.products
where nullif(btrim(<confirmed_column>), '') is not null
group by <confirmed_column>
having count(*) > 1
order by occurrences desc, model_code;
```

## 5. تحديد دوال الحفظ التي تكتب المنتجات

```sql
select
  n.nspname as function_schema,
  p.proname as function_name,
  pg_get_function_identity_arguments(p.oid) as arguments,
  pg_get_functiondef(p.oid) as definition
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname in ('public', 'erp')
  and (
    p.proname ilike '%save%product%'
    or p.proname ilike '%product%save%'
    or p.proname ilike '%create%product%'
  )
order by n.nspname, p.proname;
```

## شروط السماح بكتابة migration

- تأكيد العمود الفعلي الذي يمثل رمز الموديل، وعدم افتراض أن `sku` هو نفسه رمز الموديل.
- مراجعة تعريف دالة الحفظ الفعلية وتوقيعها وكل مستهلكيها قبل تعديلها.
- التحقق من عدم وجود قيم فارغة أو مكررة. إذا وجدت مكررات، لا تحذف ولا تعدّل أي صف؛ جهّز الفهرس في migration منفصل مشروط بمعالجة البيانات يدوياً.
- تصميم عدّاد ذري بمفتاح ماركة (ومفتاح GEN عند غيابها)، مع توليد نهائي داخل معاملة الحفظ وإعادة المحاولة عند تعارض الفهرس الفريد.
- لا يُحجز الرقم عند الضغط على زر الاقتراح؛ الاقتراح لا يستهلك العدّاد.
- يجب أن يكون الفهرس فريداً جزئياً على القيم غير NULL، وأن يتحول النص الفارغ إلى NULL عند الحفظ.
- اختبارات التزامن والحقل الفارغ يجب أن تعمل داخل معاملات مع rollback، دون إبقاء بيانات اختبار.
