# بطاقة قالب القائمة CRUD — V1

[الوصفة الحاكمة](../new_crud_feature_recipe.md) · [عقد البيانات](../screen_data_contract.md) · [شجرة النوع](../screen_type_decision.md).

**متى يستخدم؟** إدارة مجموعة كيانات مسطّحة. المستخدم يجد السجل ويقارن ويؤدي الفعل المصرح. التفاصيل والمحرر مسارات مستقلة. لا تستخدم لمستند مركب أو شجرة.

## تخطيط منطقي
```text
Desktop                               Phone
[Title / breadcrumb] [Add]            [Title] [Add]
[Scoped summary cards]                [Summary wraps]
[Search] [Filters] [Sort] [View]       [Search] [Filter/Sort controls]
[Active chips] [Clear]                [Active chips]
[Rows + row actions]                  [Cards/rows per enabled mode]
[Total] [Paging]                      [Total / paging]
```
| المنطقة | Core فعلي | الالتزام |
|---|---|---|
| إطار | CrudListScreen(config: CrudListConfig) | الصفحة thin، engine يملك header/toolbar/state/view |
| الملخص | ListStatsBar.standard / statsBuilder | 2–4 بطاقات مستندة للخادم عند تطبيق المعيار؛ لا count من الصفحة |
| استعلام | PagedQuery + PagedListCubit / sort/filterControls/activeFilters | search/filter/sort قبل paging؛ tie-break stable |
| بيانات | CrudDataSection / DataTableColumn.numeric / rowId | هوية عبر views، مبالغ وعملة ولا raw rows |
| أفعال | CrudFlowsConfig / CrudBulkConfig / CrudCapabilities | permission + row guard، لا bulk أو duplicate افتراضي بلا قرار |
| محرر | EntityEditor عبر launcher الحالي | دورة تحرير واحدة؛ dirty/busy/validation/conflict |

## حالات وعقد
initial skeleton يطابق view، refresh يحافظ على البيانات المصرحة، empty/no-results مميزان؛ count unavailable ليس صفراً. denied لا يعرض rows. Error retry محدد. عند query/scope الجديد تجاهل الرد القديم؛ filter وstats/export من نفس العقد. Per-field default وduplicate code/identity مع قرار. تقييد الإجراءات من الخادم، لا UI فقط.
## مراجعة UX وقيود التصميم
استخدم [ui-ux-pro-max](../../../.agents/skills/ui-ux-pro-max/SKILL.md) (2.15.0) مع [screen-layout-architect](../../../.agents/skills/screen-layout-architect/SKILL.md): Flutter 13/25/43/44 (قيود العرض، حالات async، semantics/text scaling) وUX 28/33/36/37 (focus/error/contrast/status). لا نسخ قيم الأبعاد أو API من نسخة Flutter أحدث. الواجهة تستخدم Core والتوكنز الحالية؛ الصور والفحص على الأجهزة الفعلية أدلة منفصلة.

## المرجع والقبول
اقرأ [BrandsScreen](../../../lib/app/features/catalog/brands/presentation/pages/brands_screen.dart) الذي يمرر config إلى المحرك؛ لا تنسخ جميع قدراته. [CrudListConfig](../../../lib/app/core/presentation/widgets/crud_list/crud_list_config.dart) يتضمن required adapters، capabilities وflows. اختبر query/search/page/sort/count/scope، صلاحية الصف وحالات failure، 360/600/900/1200 RTL/LTR والثيمين، النص الكبير. لا bypass AppDataView-only. روابط [اختبارات Core](../enforcement.md).