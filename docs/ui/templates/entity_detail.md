# بطاقة قالب تفاصيل الكيان — V1

[الوصفة الحاكمة](../recipes/detail.md) · [عقد البيانات](../screen_data_contract.md) · [شجرة النوع](../screen_type_decision.md).

**متى يستخدم؟** عرض كيان واحد بهوية ثابتة وسياق وحقول وعلاقات وإجراءات. إذا كانت المهمة إنشاء مستند ذي بنود وحالة استخدم المركب. لا تجعل التفاصيل محررًا افتراضيًا دائمًا.

```text
Desktop                             Phone
[Breadcrumb -> owner]               [Breadcrumb -> owner]
[Identity | status | amount]        [Identity / status / amount]
[Permitted actions]                 [Permitted actions wrap]
[Main groups] | [History/relations] [Main groups]
[Scoped sublists if supported]      [History/relations / sublists]
```
| المنطقة | Core فعلي | الالتزام |
|---|---|---|
| frame | DetailPageTemplate(titleKey, sections, breadcrumb, state, onRetry) | هوية ومصدر حقيقي؛ مسار رجوع صحيح |
| summary | AppDetailHeader(identity, amount, status, actions) | الرقم/المبلغ/status قبل التفاصيل، Money + snapshot |
| primary | AppPageSection + AppDetailFields | label فوق value، أعمدة حسب constraints، no unknown fake values |
| secondary | DetailPageTemplate.sideSections | تاريخ/مرفقات/علاقات مصرح بها، تحت primary في الهاتف |
| editing | EntityEditor launcher / permitted actions | دورة تحرير مركزية، صلاحية كتابة وguard؛ mutation state منفصل |
| sublists | CrudListScreen/embedded approved engine | scope المالك؛ تبويب فقط إذا مستقل ومفيد |

## حالات وعقد
Stable ID إلى scoped repository، distinguish notFound/denied/empty. حافظ على header أثناء تحميل علاقة مصرح بها؛ لا تعرض علاقة غير مصرح بها أو صفر لكلفة/رصيد غير معروف. معلومات مالية من snapshot. تحديث النطاق يمحو بيانات سابقة؛ فشل تعديل لا يمحو نجاح قراءة. لا side-effects عند مجرد فتح التفاصيل.
## مراجعة UX وقيود التصميم
استخدم [ui-ux-pro-max](../../../.agents/skills/ui-ux-pro-max/SKILL.md) (2.15.0) مع [screen-layout-architect](../../../.agents/skills/screen-layout-architect/SKILL.md): Flutter 13/25/43/44 (قيود العرض، حالات async، semantics/text scaling) وUX 28/33/36/37 (focus/error/contrast/status). لا نسخ قيم الأبعاد أو API من نسخة Flutter أحدث. الواجهة تستخدم Core والتوكنز الحالية؛ الصور والفحص على الأجهزة الفعلية أدلة منفصلة.

## المرجع والقبول
[DetailPageTemplate](../../../lib/app/core/presentation/widgets/app_page_template/section_page_templates.part.dart) فعلاً يحمل summary/detailHeader/sideSections/actions/state. [PartyDetailPage](../../../lib/app/features/parties/presentation/pages/party_detail_page.dart) يستخدمه مع breadcrumb وAppMoneyDisplayBatch. اختبر deep-link/عدم وجود/رفض وصول، فصل صلاحية القراءة والكتابة، إظهار status والمبلغ قبل secondary، روابط مصرح بها، 360/600/900/1200 RTL/LTR فاتح/داكن.