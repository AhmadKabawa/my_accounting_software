# إعدادات قوائم CRUD الفعلية

[الجرد الرئيسي والسياق](CRUD_SCREEN_UX_AUDIT.md)

## 11. فحص إعدادات القوائم الفعلية (ملفات `*_list_config.dart`)

تمت قراءة ملفات الإعدادات التالية في الفرع. هذا الفحص يثبت ما يصرّح به config فقط؛ لا يثبت أن التصميم النهائي جميل أو أن كل breakpoint يعمل.

### 11.1 نتائج مثبتة على مستوى المحرك

| النمط | النتيجة المثبتة | التقييم |
|---|---|---|
| Brands | `table/cards/grid`، فلاتر وactive chips، StatsCubit، `CrudFlowsConfig` و`CrudBulkConfig`، card وgrid renderer | مرجع تطبيقي جيد مبدئياً؛ يلزم فحص العدد والموبايل |
| Colors | نفس بنية Brands تقريباً: 3 view modes، stats، filters، flows، bulk، card/grid | مرجع ثانٍ جيد؛ لا يعني تطابق جودة المحتوى |
| Attributes | table/cards، stats، filters، duplicate وbulk | جيد من ناحية تغطية capabilities؛ grid غير مفعّل |
| Categories | table/cards، stats مخصص، filters، duplicate وbulk | يحتاج اختبار hierarchy وسياق الأب |
| Product types | table/cards/grid، stats، filters، duplicate وbulk | يحتاج تدقيق كثافة البيانات وبنية السمات |
| Genders | table/cards، stats، filters، bulk/flows | grid غير مفعّل |
| Option sets | table/cards، stats، filters؛ duplicate وbulk معطلان | قرار معقول إذا كانت الخيارات تدار بمحرر مستقل؛ تحقق من ذلك |
| Sports | table/cards/grid، stats، filters، bulk/flows | افحص هل grid يضيف قيمة فعلية |
| Tags | table/cards/grid، stats، filters، bulk/flows | افحص هل grid مفيد أم مجرد تكرار |
| Units | table/cards، stats، filters، bulk/flows | عرض البطاقات على الهاتف مرشح؛ لا حاجة مثبتة لـgrid |
| Age groups | table/cards/grid، filters، flows؛ لا يظهر statsBuilder في config | لا تضف stats تلقائياً؛ قرر إن كانت مؤشرات العمر مفيدة |
| Care instructions | filters، flows، bulk معطل؛ لا يظهر viewModes أو statsBuilder | راجع defaults في المحرك قبل الحكم على الواجهة |
| Collections | table/cards/grid، filters، flows؛ لا يظهر statsBuilder | grid يحتاج تبريراً من نوع المحتوى |
| Countries | filters، bulk/flows؛ لا يظهر viewModes أو statsBuilder | افحص default view mode في المحرك |
| Fabric types | filters، bulk/flows؛ لا يظهر viewModes أو statsBuilder | نفس الملاحظة: لا تفترض أن غياب الخاصية يعني غيابها runtime |
| Materials | filters، bulk/flows؛ لا يظهر viewModes أو statsBuilder | راجع قابلية تمييز المواد في cards |
| Seasons | filters، flows؛ bulk معطل؛ لا يظهر viewModes أو statsBuilder | غالباً الجدول/البطاقات يكفيان؛ لا تضف grid دون سبب |
| Size groups | table/cards، stats، filters، bulk/flows | تابعها ضمن سياق نظام المقاسات |
| Sizes | table/cards، stats، filters، bulk/flows | يجب أن يوضح card المجموعة/النظام حتى لا تضيع العلاقة |
| Size systems | table/cards، stats، filters، bulk/flows | قيّم تكرار stats بين النظام والمجموعات |
| Currencies | table/cards، filters، flows؛ لا يظهر statsBuilder | لا توجد حاجة واضحة لمؤشرات كثيرة؛ دقة العملة/الرمز أهم |
| Exchange rates | table/cards، filters، flows؛ لا يظهر statsBuilder | فلاتر التاريخ/العملة هي الأساس؛ تحقق من فرز التاريخ |
| Banks | table/cards، stats، filters محدودة (filterControls فارغة) وflows | احتمال عدم اتساق: active filters موجودة لكن controls فارغة؛ افحص ما إذا كانت هناك فلاتر من مصدر آخر |
| Bank accounts | table/cards، stats، filters، flows | تأكد أن stats ضمن البنك الحالي لا إجمالي كل البنوك |
| Cashboxes | table/cards، 3 StatItem في ListStatsBar، filters، flows | الإحصاءات موجودة؛ تحقق من دلالتها ونطاق الصلاحية |
| Cashbox currencies | table/cards، البحث معطل، stats معطلة، controls/chips فارغة | مقبول إن كانت القائمة صغيرة ومقيدة بالصندوق؛ غير مناسب إذا كبرت البيانات |
| Financial accounts | table/cards، مجموعتا stats منفصلتان: حسب مؤشرات الحسابات وحسب النوع، active filters، flows | خطر ازدحام أعلى الصفحة؛ ادرس دمجها أو جعل المجموعة الثانية ثانوية |
| Finance master (categories/reasons) | cards/table، stats، flows؛ filterControls فارغة | التبديل حسب kind query مهم؛ افحص وضوحه وظهور الفلاتر النشطة |
| Branches | table/cards، filters، stats معطلة صراحة | مناسب إذا كان العدد صغيراً؛ لا تضف أرقاماً زخرفية |
| Warehouses | table/cards، filters، stats من counts | تحقق من اختلاف counts حسب الفرع/النطاق |
| Parties | table/cards، stats، filters، bulk/flows | لا تعرض رصيداً أو بيانات مالية إلا بصلاحية واضحة ومصدر موثوق |
| Price lists | filters وflows؛ لا يظهر statsBuilder أو viewModes في config | افحص defaults؛ الفترة/العملة والحالة أهم من بطاقات شكلية |
| Price rules | filters وflows؛ duplicate معطل؛ لا يظهر statsBuilder أو viewModes | قواعد التسعير تحتاج عرض الشروط والأولوية لا مجرد بطاقة اسم |
| Print templates | table/cards، filters، bulk/flows | bulk يجب أن يقتصر على عمليات آمنة مثل الحالة؛ لا حذف/تعديل جماعي غير مبرر |

### 11.2 ملاحظات مثبتة تحتاج قراراً

1. **تفاوت viewModes:** بعض configs تعلن table/cards/grid، وبعضها table/cards، وبعضها لا يصرح بها. لا يجوز تصنيف الأخيرة مخالفة قبل مراجعة default في `CrudListConfig` و`CrudListScreen`. لكن يجب أن يسجل كل Brief الأوضاع المقصودة صراحة، خصوصاً إن كان اختلاف defaults غير مقصود.
2. **تفاوت stats:** ليست كل القوائم بحاجة لإحصاءات. الإعدادات التي لا تحتوي `statsBuilder` أو تضبط `showStats: false` لا تعرض إحصاءات feature-specific بحسب هذا config. القرار الصحيح يعتمد على المهمة ومصدر البيانات، لا على توحيد العدد قسراً.
3. **Bank filters (تم التحقق):** لا توجد مخالفة. بطاقات الحالة في `BankStatsBar` هي أدوات الفلترة نفسها؛ اختيار all/active/inactive يحدّث `BankQuery.active`، و`bankActiveFilters` يعرض chip قابلاً للإزالة. لذلك `filterControls: (_) => const []` صحيح ولا ينبغي إضافة فلتر حالة مكرر في FilterBar.
4. **Financial accounts stats:** وجود مجموعتي `ListStatsBar` يرفع احتمال تضخم رأس الشاشة. يلزم فحص بصري لمعرفة هل هما مجموعتان متعاقبتان أم تبديل حسب نوع/حالة؛ لا نحكم دون رؤية التنفيذ.
5. **Cashboxes:** ثلاث StatItem مثبتة في config. افحص قابلية قراءة الثلاث على الهاتف؛ التوصية المبدئية 2-up عند العرض الكافي، وإلا عمود/تمرير، لا تصغير النص.
6. **الصفحات التابعة:** Bank accounts وCashbox currencies وSize groups/sizes يجب أن تبقي parent scope ظاهراً في breadcrumb/header، وتمنع فقدانه عند البحث أو التصفية.
7. **القوائم ذات bulkSelection=false:** Care instructions وOption sets وSeasons وغيرها لا ينبغي إضافة تحديد جماعي تلقائياً. يلزم تبرير العملية الجماعية واختبارها.
8. **القراءة فقط:** `costs_history_list_config.dart` و`balances_list_config.dart` و`purchase_invoices_list_config.dart` لا تُقاس على أنها CRUD عادي؛ read-only capabilities يجب أن تمنع mutation حتى لو استعملت نفس engine.

### 11.3 سياسة الإحصاءات النهائية المقترحة

| عدد البطاقات | متى يستخدم | الهاتف |
|---|---|---|
| 0 | لا يوجد سؤال قرار واضح أو البيانات غير موثوقة/مكلفة | لا مساحة محجوزة |
| 1 | مؤشر تحذير/حالة حاسمة فقط | عرض كامل؛ لا تحوله إلى صف فارغ |
| 2 | مقارنة أساسية (مثلاً نشط/موقوف) | غالباً 2-up إذا بقي العنوان والرقم واضحين |
| 3 | ثلاث حالات متمايزة تؤثر في العمل | 2-up ثم الثالثة بعرض كامل، أو صف قابل للتمرير إذا ثبتت سهولة الوصول |
| 4 | فقط عند وجود أربع قرارات مستقلة ومتكررة | لا تضغط أربع بطاقات في صف الهاتف |
| أكثر من 4 | غير موصى به في رأس قائمة CRUD | انقل التفصيل إلى تقرير/لوحة مخصصة |

معيار البطاقة: اسم مقياس مفهوم، قيمة وتاريخ/نطاق عند الحاجة، skeleton/error، صلاحية، مصدر خادمي، ونقرة لا تعمل إلا إذا طبقت فلترًا حقيقياً. البطاقة المعلوماتية لا توحي بأنها زر.
