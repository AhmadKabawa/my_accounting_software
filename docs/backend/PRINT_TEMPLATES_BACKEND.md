# PRINT_TEMPLATES_BACKEND.md — عقد قوالب الطباعة وبيانات الطباعة

> **تاريخ المطابقة:** 2026-12-17  
> **المشروع:** Supabase `test vaude store with claude` — `mgtkjmkaydqrugvhplci`  
> **الحالة عند الفحص:** `ACTIVE_HEALTHY`  
> **مصدر التوثيق:** قراءة migrations المسجلة وPostgreSQL catalog وRLS/grants وStorage metadata في المشروع المتصل، بالإضافة إلى تقرير اختبارات SQL المقدم مع طلب التوثيق.

هذا المستند عقد بين backend وFlutter. لا يصف واجهة الطباعة أو codec بعينه؛ بنية `definition` التفصيلية مسؤولية codec في Flutter.

## 1. سجل migrations

المigrations الخمس التالية موجودة في سجل Supabase للمشروع:

| version | name | المسؤولية |
|---|---|---|
| `20261217025859` | `print_templates_table` | إنشاء `public.print_templates` والقيود والفهارس وRLS والتدقيق |
| `20261217025913` | `print_templates_permission_and_error_codes` | الصلاحية 47 ورموز ERP31/ERP32 |
| `20261217025938` | `save_print_template_rpc` | RPC الحفظ والتحقق والتزامن المتفائل |
| `20261217030034` | `get_product_print_data_rpc` | RPC تجميع بيانات الطباعة والأسعار |
| `20261217030121` | `print_assets_storage_bucket` | bucket الصور وسياسات التخزين |

## 2. جدول القوالب

الجدول: `public.print_templates`.

| العمود | الدلالة |
|---|---|
| `id` | مفتاح أساسي identity |
| `uuid` | معرف UUID متزامن |
| `origin_node_id` | عقدة المنشأ، افتراضياً العقدة 1 |
| `name` | اسم القالب، 1–120 حرفاً |
| `kind` | `label` أو `price_tag` أو `sheet` |
| `printer_role` | `label` أو `receipt` أو `document` |
| `width_mm` | العرض بالملليمتر، أكبر من 0 وحتى 1000 |
| `height_mm` | الارتفاع الاختياري، أكبر من 0 وحتى 2000 |
| `schema_version` | إصدار بنية مستقل عن codec، افتراضياً 1 |
| `definition` | كائن JSON لا يتجاوز 256 KiB |
| `is_default` | القالب الافتراضي لنوعه |
| `is_active` | حالة التفعيل؛ لا حذف فعلي للقالب |
| `updated_by` | المستخدم الذي أجرى آخر حفظ |
| `created_at`, `updated_at` | طوابع الإنشاء والتحديث |

قيود وفهارس مهمة:

- الاسم فريد دون حساسية لحالة الأحرف.
- يوجد قالب افتراضي واحد كحد أقصى لكل `kind`.
- القالب المعطل لا يمكن أن يبقى افتراضياً.
- فهارس UUID، الاسم الفريد، الافتراضي حسب النوع، والنوع/التفعيل.
- التدقيق مرتبط بآلية `audit_logs` المعتمدة في المشروع.

### RLS وامتيازات الجدول

- RLS مفعّل.
- `authenticated` يملك SELECT؛ سياسة القراءة تسمح للمستخدم المسجل بقراءة القوالب.
- `anon` لا يملك SELECT أو DML.
- `authenticated` لا يملك INSERT/UPDATE/DELETE مباشرة. امتيازات DML موجودة لـ`service_role` فقط.
- لا تتجاوز هذه القاعدة عبر Supabase client بكتابة مباشرة؛ استخدم `save_print_template` للحفظ.

## 3. صلاحية وأخطاء الطباعة

### الصلاحية

- code: `print.templates.manage`
- id: `47`
- module: `print`
- الاسم: إدارة قوالب الطباعة.
- حسب إعداد الصلاحيات المطبق في migration، مخصصة لمدير النظام.
- `save_print_template` تستدعي `erp.require_perm(array['print.templates.manage'])` داخل الخادم.
- ACL للدالة يمنح EXECUTE إلى `authenticated` و`service_role`، وليس `anon`; وجود EXECUTE لا يغني عن فحص الصلاحية داخل جسم الدالة.

### رموز الأخطاء

| الرمز | المفتاح | الاستخدام |
|---|---|---|
| `ERP31` | `PRINT_TEMPLATE_VERSION_CONFLICT` | نسخة القالب تغيّرت بعد أن قرأها العميل؛ أعد التحميل قبل الحفظ |
| `ERP32` | `PRINT_TEMPLATE_INVALID` | نوع/قياسات/بيانات تعريف القالب غير صالحة |

## 4. RPC: حفظ القالب

**Endpoint:** `POST /rest/v1/rpc/save_print_template`

**Signature:**

```sql
public.save_print_template(
  p_template_id bigint,
  p_expected_updated_at timestamptz,
  p_payload jsonb
) returns jsonb
```

مثال إنشاء:

```json
{
  "p_template_id": null,
  "p_expected_updated_at": null,
  "p_payload": {
    "name": "ملصق المنتج",
    "kind": "label",
    "printer_role": "label",
    "width_mm": 50,
    "height_mm": 30,
    "schema_version": 1,
    "definition": {"elements": []},
    "is_default": true,
    "is_active": true
  }
}
```

التعديل يستخدم `p_template_id` الحالي و`p_expected_updated_at` بالقيمة التي أعادها آخر SELECT، ويرسل في `p_payload` الحقول التي تغيرت فقط.

الحقول المعروفة في payload: `name`, `kind`, `printer_role`, `width_mm`, `height_mm`, `schema_version`, `definition`, `is_default`, `is_active`.

سلوك الحفظ:

1. يتطلب `print.templates.manage`.
2. عند الإنشاء، يبدأ `schema_version=1`, `is_active=true`, `is_default=false` إذا لم ترسل قيم بديلة.
3. عند التعديل، `p_expected_updated_at` إلزامي ويجب أن يطابق `updated_at` الحالي؛ وإلا ERP31.
4. التعديل جزئي؛ القيم غير المرسلة تبقى كما هي.
5. يتحقق من الاسم والنوع ودور الطابعة والأبعاد وإصدار البنية ونوع وحجم `definition`.
6. يمنع HTML/Script وعناصر تضمين/وسائط HTML وفق فحص الخادم؛ لا ترسل HTML إلى `definition`.
7. إذا أصبح القالب افتراضياً، تُسقط صفة الافتراضي عن القالب السابق من النوع نفسه.
8. إذا عُطّل القالب، تزال عنه صفة الافتراضي. طلب جعل قالب معطل افتراضياً مرفوض.
9. لا يوجد حذف فعلي؛ استخدم `is_active=false`.
10. يعيد صف القالب المحفوظ بصيغة JSON، بما فيه `updated_at` الجديد.

ملاحظات codec:

- قيمة قاعدة البيانات هي `price_tag`، لا `priceTag`.
- `definition` كائن حتى 256 KiB؛ قاعدة البيانات تتحقق من نوعه وحجمه ومنع HTML، لكنها لا تتحقق من أسماء مفاتيح عناصر codec.
- codec في Flutter هو المرجع النهائي لبنية `definition`. عمود `schema_version` مستقل عن إصدار codec داخل `definition`: القيم القديمة تستخدم `definition.schemaVersion=1`، والإصدار الجديد يستخدم `definition.codecVersion=2`. عند القراءة يظل عمود DB هو `PrintTemplate.schemaVersion`، ولا يغيّر `codecVersion`. يبقى `schema_version=1` حتى migration خلفية مستقلة ومعتمدة.
- لا تفترض أن تجاهل مفاتيح JSON غير المعروفة في RPC يعني أنها جزء من العقد؛ أرسل الحقول الموثقة فقط.

## 5. RPC: بيانات الطباعة

**Endpoint:** `POST /rest/v1/rpc/get_product_print_data`

**Signature:**

```sql
public.get_product_print_data(
  p_variant_ids bigint[],
  p_price_list_ids bigint[] default null,
  p_currency_ids bigint[] default null,
  p_at timestamptz default now()
) returns jsonb
```

مثال body:

```json
{
  "p_variant_ids": [101, 102],
  "p_price_list_ids": [1],
  "p_currency_ids": [1, 2],
  "p_at": "2026-12-17T00:00:00Z"
}
```

الحدود وإزالة التكرار:

- حتى 500 variant ID، و5 price-list IDs، و4 currency IDs.
- تزال المعرفات المكررة قبل الاستعلام؛ يحافظ ترتيب المتغيرات والعملات على ترتيب الإدخال.
- المعرفات غير الموجودة لا تفشل الطلب؛ تظهر في `missing_variant_ids`.
- يجب أن تكون قوائم الأسعار والعملات المطلوبة موجودة وفعالة.

البيانات المعادة لكل عنصر:

- تعريف المتغير وSKU واسمه وحالته.
- المنتج: الاسم، model code، الوصف، الحالة، العلامة التجارية وبلد المنشأ.
- اللون النهائي ومكوناته (اسم اللون، الكود اللوني، الجزء، النسبة، اللون الأساسي).
- المقاس.
- الخامات والأقمشة.
- تعليمات العناية.
- الباركودات النشطة.
- الأسعار بحسب القوائم والعملات المطلوبة.

الأسعار:

- يستخدم الخادم `resolve_price_detail` للتسوية والتحويل والتقريب؛ لا تنفذ التحويل أو التقريب مرة ثانية في Flutter.
- السعر الأصلي يحمل `approximate: false`، والسعر المحول يحمل `approximate: true`.
- السعر غير الموجود يعاد بحالة `missing` للقائمة المعنية.
- سعر الصرف غير الموجود يعاد بحالة `rate_missing` وقيمة amount فارغة؛ لا يفشل الطلب كله.
- حالات ERP الأخرى الخاصة بسعر قائمة/عملة معينة يمكن أن تظهر كـ`unavailable` داخل عنصر السعر.
- **التكلفة لا تُعاد أبداً** من هذه الدالة؛ لا تحاول استخراجها من استجابة الطباعة.

### الصلاحيات وحدود النطاق — مهم

- الدالة تتطلب مستخدماً مسجلاً أو service context. ACL يمنح EXECUTE إلى `authenticated` و`service_role` ولا يمنحه إلى `anon`.
- عند طلب الأسعار (أي عند تمرير قائمة أسعار) تشترط الدالة `catalog.manage` أو `pricing.manage`، وتتحقق أن كل قائمة فعالة.
- الدالة لا تستدعي `get_allowed_price_lists` ولا تطبق ربط المستخدم بقوائم الأسعار. لذلك من يحمل `catalog.manage` أو `pricing.manage` يمكنه طلب أسعار أي قائمة فعالة بمعرفها.
- لا تعتمد على هذا RPC كحد تفويض لقوائم أسعار المستخدم/الفرع. يجب معالجة النطاق في backend قبل اعتماد سيناريو يتطلب تقييد القوائم حسب المستخدم.

## 6. Storage: print-assets

| الخاصية | القيمة |
|---|---|
| bucket | `print-assets` |
| القراءة | عامة |
| الحد الأقصى | 2,097,152 bytes (2 MiB) |
| MIME المسموح | `image/png`, `image/jpeg`, `image/webp` |
| SVG | غير مسموح |

مسارات الكائنات التي يعتمدها Flutter تكون مفاتيح نسبية داخل bucket، بلا URL أو مسار مطلق أو `.`/`..` أو backslash. لا تُخزَّن بايتات الصورة داخل `definition`؛ يحتفظ القالب بمفتاح الأصل فقط. يجب التحقق من التوقيع الفعلي والأبعاد بعد جلب الملف، ولا يكفي MIME المرسل من العميل.

سياسات Storage:

- SELECT: عام للملفات داخل هذا bucket.
- INSERT/UPDATE/DELETE: `authenticated` مع `print.templates.manage`.
- استبدال ملف موجود يتطلب سياسات INSERT وSELECT وUPDATE المتوافقة مع سلوك Storage upsert؛ لا تفترض أن INSERT وحده يكفي.
- لا تضع service-role key في Flutter.

## 7. تعليمات تنفيذ Flutter

1. أضف `print.templates.manage` إلى `KnownPermissionCodes`؛ لا تسقطه عند parsing للصلاحيات.
2. أضف ERP31 وERP32 إلى `ErpErrorKeys` أو `ServerErrorKeys` مع رسائل عربية مناسبة.
3. استخدم `kind='price_tag'` عند التخاطب مع قاعدة البيانات، مع تحويله إلى enum/codec محلياً عند الحاجة.
4. حافظ على `updated_at` الذي قرأته، وأرسله في `p_expected_updated_at` عند التعديل. عند ERP31 أعد تحميل النسخة واعرض تعارضاً واضحاً؛ لا تعِد الإرسال آلياً فوق نسخة أحدث.
5. أرسل `definition` ككائن JSON فقط، واجعل codec يتحقق من المفاتيح والأنواع والإصدارات قبل استدعاء RPC.
6. لا تنفذ حذفاً؛ اعرض تعطيل القالب كعملية `is_active=false`.
7. لا تنفذ عمليات كتابة مباشرة على الجدول؛ استدعِ RPC فقط.
8. عند طباعة مجموعة كبيرة، جزّئها إلى دفعات لا تتجاوز 500 متغير، و5 قوائم أسعار، و4 عملات لكل طلب.
9. تعامل مع `missing_variant_ids`, `missing`, و`rate_missing` كحالات بيانات طبيعية قابلة للعرض، لا كفشل كامل للطلب.
10. لا تعرض التكلفة في مخرجات الطباعة اعتماداً على هذا RPC؛ ليست ضمن عقده.
11. لا تفترض أن صلاحية pricing/catalog تحدد قائمة السعر المسموحة للمستخدم؛ راجع تحذير النطاق في §5.
12. الصور المرفوعة يجب أن تكون PNG/JPEG/WebP وألا تتجاوز 2 MiB؛ لا ترفع SVG.

## 8. الاختبارات وحالة التحقق

### نتائج اختبار التنفيذ المقدمة

الاختبارات المذكورة نفذت داخل كتلة/معاملة ألغيت في النهاية؛ لم تترك بيانات اختبار. شملت:

- الإنشاء والتعديل الجزئي وتعارض النسخة ERP31.
- رفض HTML ونوع غير معروف وعرض نصي ERP32.
- تبديل القالب الافتراضي ومنع الاسم المكرر (23505).
- رفض الكتابة المباشرة لمستخدم عادي (42501) ورفض الحفظ دون الصلاحية (ERP16)، مع السماح بالقراءة.
- إزالة تكرار variant IDs، وإرجاع المعرفات المفقودة ضمن `missing_variant_ids`.
- تحويل السعر والتقريب في الخادم (المثال المبلغ عنه: 4.80$ إلى 740 ل.س)، وعدم فشل الاستجابة عند غياب السعر أو سعر الصرف في اختبارات المحاكاة.

### مطابقة مستقلة أجريت أثناء إعداد هذا المستند

- المشروع موجود وحالته `ACTIVE_HEALTHY`، وهو المشروع المسمى `test vaude store with claude`.
- migrations الخمس موجودة في سجل المشروع بالأسماء والإصدارات أعلاه.
- `public.print_templates` موجود وRLS مفعّل، وعدد صفوفه صفر.
- دالتا `save_print_template` و`get_product_print_data` موجودتان بالتواقيع الموثقة.
- الصلاحية 47 ورمزا ERP31/ERP32 موجودة.
- bucket `print-assets` موجود بالإعدادات الموثقة، وسياسات القراءة/الكتابة الأربع موجودة.
- امتيازات الجدول: authenticated SELECT فقط؛ لا DML مباشر له أو لـanon.

### حدود لم تثبت بعد

- اختبارات PostgREST HTTP/JWT الفعلية ومصفوفة الأدوار الكاملة لم تُثبت في هذا التوثيق.
- لم تتوفر في بيانات المشروع الحية حالة سعر ناقص أو سعر صرف ناقص؛ يلزم fixture اختبار مضبوط لإثبات هاتين الحالتين end-to-end.
- لم أجرِ طباعة فعلية على طابعة/جهاز؛ إعدادات الطابعة المحلية وسلوك الطباعة المادية خارج عقد قاعدة البيانات.
- تحذير نطاق قوائم الأسعار في §5 يحتاج قراراً/إصلاحاً backend قبل الاعتماد في بيئة متعددة القوائم المقيّدة.

## 9. مراجع داخلية

- [DATA_MODEL.md §23](DATA_MODEL.md#23-قوالب-الطباعة-وبيانات-الطباعة--2026-12-17)
- [SUPABASE_API_INTEGRATION.md — قوالب الطباعة](SUPABASE_API_INTEGRATION.md)
- [BACKEND_REQUESTS.md](BACKEND_REQUESTS.md)


### P4.1 management-list client behavior

- The current PostgREST contract exposes a full-list read (limit 500) and the save RPC; it does not expose server-side search, sort, or pagination parameters for this feature.
- The management screen fetches the collection once, then performs debounced search, name/type sorting, and page slicing locally. It currently caps the remotely fetched collection at the data-source limit of 500 rows.
- Writes always use save_print_template; archive is is_active=false, never DELETE. Rename uses id plus the last updated_at as optimistic concurrency token. ERP31 is shown as a conflict and is not retried over a newer version.
- print.templates.manage is required from the get_my_access() snapshot before loading or mutating. Permission state is fail-closed. If the remote collection could not be refreshed, cached rows are marked stale and mutations are disabled.


### P4.1 client management list

- The current remote read contract returns up to 500 rows; it does not expose server-side search, sorting, or pagination for print templates. Flutter caches the fetched collection and applies search, name/type sorting, and page slicing locally.
- Rename and status changes use save_print_template with the row id and last updated_at as the optimistic concurrency token. ERP31 is surfaced as a conflict; the client does not retry by overwriting a newer version.
- Archiving is is_active=false. There is no hard DELETE path. Built-in templates are immutable and can only be copied into a new custom row.
- print.templates.manage is checked from get_my_access before reads and writes. A failed remote refresh marks cached rows stale and disables mutation.
