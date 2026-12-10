# فحص مخطط رمز الموديل — نتائج فعلية وتاريخ التحقق

**تم التحقق من مشروع الاختبار**

**المشروع:** `mgtkjmkaydqrugvhplci` — `test vaude store with claude`  
**تاريخ الفحص:** 2026-12-10  
**النطاق:** قراءة المخطط والبيانات قبل DDL؛ ثم تطبيق migration مخصص لتوليد رموز الموديل واختبار المسارات. لم تُعدّل السجلات الخمسة الموجودة.

## نتائج ما قبل الترحيل

- جدول `public.products` يحتوي `model_code varchar(100)`.
- جدول `public.brands` يستخدم `slug` ولا يحتوي عمود code مخصصاً؛ فهرس `brands_slug_key` يضمن تفرد slug، لذلك اشتُق prefix منه بعد تحويله إلى أحرف لاتينية كبيرة وتطبيع الفواصل.
- أطول brand slug كان 12 حرفاً، ولم توجد slugs فارغة.
- قبل الترحيل كان هناك 5 منتجات: 3 برموز موجودة و2 بقيمة NULL.
- لم توجد قيمة فارغة أو whitespace-only في `model_code`.
- لم توجد رموز مكررة غير NULL.
- لم يوجد index فريد خاص بـ`model_code`، ولا Trigger مخصص له.
- لا توجد تغييرات بيانات تصحيحية مطلوبة قبل إنشاء الفهرس.

## تصميم التنفيذ الذي تم تطبيقه

- جدول عدادات `erp.product_model_code_counters`، مفتاحه prefix.
- تخصيص ذري عبر `INSERT ... ON CONFLICT ... DO UPDATE ... RETURNING`.
- Prefix الماركة من `brands.slug`؛ وعند عدم وجود ماركة يستخدم `GEN`.
- الصيغة: `PREFIX-00001`، خمسة أرقام متسلسلة.
- اقتراح الرمز عبر `public.suggest_product_model_code` لا يحجز عداداً.
- التخصيص النهائي يحدث داخل RPC الإنشاء أو الحفظ، مع إعادة المحاولة عند تصادم الفهرس.
- `''` وwhitespace-only تتحول إلى NULL؛ والرموز اليدوية غير الفارغة تبقى كما أدخلها المستخدم.
- أضيف فهرس فريد جزئي على `products(model_code)` حيث القيمة ليست NULL.
- لم يتغير عقد الباركود أو ربطه بالعبوات.

## الترحيلات المطبقة على مشروع الاختبار

1. `20261210213950 cat02_product_model_code_generation` — جدول العداد، الدوال، RPC الاقتراح، الفهرس، وواجهتا الإنشاء والحفظ.
2. `20261210214022 cat02_model_code_jsonb_cast_fix` — تصحيح cast صريح لمفاتيح JSONB.
3. `20261210214047 cat02_model_code_header_operator_precedence_fix` — تصحيح أقواس استخراج header قبل طرح مفاتيح JSONB.
4. `20261210215344 cat02_model_code_restore_invoker_security` — إعادة دوال الإنشاء والحفظ والاقتراح إلى SECURITY INVOKER، وحصر SECURITY DEFINER في دوال العداد/المعاينة الداخلية.

أعاد هذا الترحيل أسماء الدوال العامة الأصلية بعد إزالة الأغلفة المؤقتة، ثم عدّل bodies لدوال الإنشاء والحفظ مباشرةً مع الحفاظ على التواقيع وRLS. الدوال الداخلية للعداد/المعاينة وحدها SECURITY DEFINER وتستخدم `search_path = ''` وفحص `catalog.manage`.

## نتائج الاختبارات الفعلية

- **اختبار SQL داخل معاملة مع ROLLBACK:** **PASS** الاقتراح لا يحجز، collision retry في الإنشاء والحفظ الكامل B-57، NULL عند الإنشاء والتحديث، والتخصيص النهائي عبر `save_product_definition_full`. ظهر marker `MODEL_CODE_TESTS_PASS` بعد assertions الأمان.
- **اختبار تزامن بجلسَتين مستقلتين:** <badge color="success">PASS</badge> عمليتا إنشاء متوازيتان أعادتا `SAMPLE-BRAND-00001` و`SAMPLE-BRAND-00002` دون تكرار.
- بعد التصحيح الأمني إلى SECURITY INVOKER، أُعيد اختبار جلستين متوازيتين وأنتجتا `SAMPLE-BRAND-00003` و`SAMPLE-BRAND-00004` (product IDs 42 و43). حُذفت الصفوف بعد التحقق وبقي العداد عند 4؛ الأرقام لا يعاد استخدامها وهذا متوقع.
- لم تُجرَ اختبارات REST/JWT عبر HTTP؛ الاختبارات المنفذة استدعاءات SQL بدور authenticated مع JWT claims.
- اختبارات Flutter/Dart وanalyze لم تُشغّل من هذه الجلسة؛ يلزم CI لتأكيد التجميع والسلوك البصري.

## تنبيهات وحدود

- prefix الماركة مشتق من slug لعدم وجود حقل brand code في المخطط الحالي. إذا أُضيف حقل code لاحقاً، يحتاج القرار إلى migration وتحديث prefix.
- التسلسل خاص بالـprefix، والفهرس يضمن تفرد model_code عالمياً.
- اقتراح الرمز قد يتغير قبل الحفظ بسبب طلب متزامن؛ لذلك لا يعتبر الاقتراح حجزاً أو ضماناً للرمز النهائي.
- لا تُشغّل migrations على production قبل مراجعة CI وREST/JWT ونسخة احتياطية.

## استعلامات الفحص الأصلية

الاستعلامات التالية بقيت للرجوع وإعادة الفحص في بيئة أخرى. هي قراءة فقط ولا تنفذ DDL.

```sql
select a.attname, format_type(a.atttypid, a.atttypmod), a.attnotnull
from pg_attribute a
join pg_class c on c.oid = a.attrelid
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relname = 'products'
  and a.attnum > 0 and not a.attisdropped;

select i.relname, pg_get_indexdef(ix.indexrelid)
from pg_index ix
join pg_class t on t.oid = ix.indrelid
join pg_class i on i.oid = ix.indexrelid
join pg_namespace n on n.oid = t.relnamespace
where n.nspname = 'public' and t.relname = 'products';

select count(*) filter (where model_code = '') as empty_codes,
       count(*) filter (where model_code is null) as null_codes
from public.products;

select model_code, count(*)
from public.products
where model_code is not null and btrim(model_code) <> ''
group by model_code
having count(*) > 1;
```
