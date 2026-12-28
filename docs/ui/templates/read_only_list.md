# بطاقة قالب قائمة القراءة أو السجل — V1

[الوصفة الحاكمة](../recipes/read_only_list.md) · [عقد البيانات](../screen_data_contract.md) · [شجرة النوع](../screen_type_decision.md).

**متى يستخدم؟** قائمة نتائج/تاريخ لا تعدّل سجلها من هذه الشاشة، حتى إن كان المصدر قابلاً للإدارة بمسار آخر. ليس نوعاً موازياً لمحرك CRUD.

```text
Desktop                             Phone
[Title / breadcrumb / scope]        [Title / scope]
[Server summary / counts]           [Summary wraps]
[Search | Relevant filter | Sort]   [Search / filter / sort]
[Date | source | state | value]     [Record identity and value]
[Open source when authorized]       [Open authorized source]
[Count and pagination]              [Count / pagination]
```
| المنطقة | Core فعلي | الالتزام |
|---|---|---|
| إطار | CrudListScreen + CrudListConfig + CrudDataSection | نفس المحرك، ليست شاشة بيانات خام |
| capabilities | CrudCapabilities | showAddAction=false, showRowActions=false, duplicate=false, bulkSelection=false عند عدم وجود أفعال؛ onRowTap لمصدر متاح |
| بيانات | PagedQuery/PagedListCubit | ترتيب فعلي ومجموع scoped، وقت/actor فقط إذا موجود |
| عرض | table/card modes من config | قارئ التاريخ يرى identity، عملة، حالة ونطاق؛ لا زر تعديل |
| export | extraToolbarActions إذا عقد مصرح | نفس الاستعلام والصلاحية وقواعد masking؛ لا زر وهمي |

## حالات وعقد
فصل loading/refresh، empty/no-results، denied/error ونتيجة count غير متاحة. فلترة الخادم قبل paging، ترتيب ثابت لا إعادة كتابة السجل. فشل جلب مصدر مرتبط لا يعني فقد السجل؛ الرابط يظهر فقط عند صلاحية الوصول الفعلية. لا تسريب بيانات من نطاق سابق. أفعال الواجهة ليست حماية خادمية.
## مراجعة UX وقيود التصميم
استخدم [ui-ux-pro-max](../../../.agents/skills/ui-ux-pro-max/SKILL.md) (2.15.0) مع [screen-layout-architect](../../../.agents/skills/screen-layout-architect/SKILL.md): Flutter 13/25/43/44 (قيود العرض، حالات async، semantics/text scaling) وUX 28/33/36/37 (focus/error/contrast/status). لا نسخ قيم الأبعاد أو API من نسخة Flutter أحدث. الواجهة تستخدم Core والتوكنز الحالية؛ الصور والفحص على الأجهزة الفعلية أدلة منفصلة.

## المرجع والقبول
[PurchaseInvoicesScreen](../../../lib/app/features/purchasing/invoices/presentation/pages/purchase_invoices_screen.dart) و[CostsHistory config](../../../lib/app/features/costs/presentation/costs_history_list_config.dart) أمثلة على محرك القراءة؛ راجع contracts، لا تنسخ scope snapshot كهوية افتراضية. اختبر read-only capabilities، ترتيب وبحث/فلترة/صفحة/count، صلاحية الرابط والتصدير، long values والعروض 360/600/900/1200 RTL/LTR فاتح/داكن.