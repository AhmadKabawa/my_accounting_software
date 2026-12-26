# قواعد دراسة قدرات قالب الشاشة

القالب مرجع يُدرس قبل التنفيذ، وليس واجهة تُنسخ. [Screen Design Brief](screen_capabilities.md) هو العقد الوحيد للقرارات. لكل قدرة حدّد الهدف والبيانات والصلاحيات ومكوّن Core، ثم نعم/لا مع سبب؛ لا تملأ الشاشة بعناصر غير مفيدة ولا تُخفِ قدرات لازمة بلا مبرر.

## 1. بطاقات الملخص
- الهدف الأول عرض أهم مؤشرين إلى أربعة أو تجميع فكرة الشاشة، لا تحويل كل البطاقات إلى أزرار فلترة.
- تُضاف بطاقة تفاعلية فقط إذا تطابق المؤشر مع قيمة فلتر حقيقية؛ اعكس الاختيار الحالي واسمح بالعودة إلى الإجمالي. احسب الملخص ضمن نطاق الوصول، ووضّح أثر بقية الفلاتر، وحدّثه بعد التغيير.
- بطاقات الملخص إلزامية وفق [معيار الشاشة](screen_standard.md). عند غياب تجميع مالي موثوق استخدم عدّ الخادم وسجّل طلب backend. ميّز التحميل والقيمة غير المتاحة من الصفر المؤكد.
- المرجع: [BrandStatsBar](../../lib/app/features/catalog/brands/presentation/widgets/brand_stats_bar.dart) و[إعداد الماركات](../../lib/app/features/catalog/brands/presentation/brands_list_config.dart): ListStatsBar، StatItem، statsBuilder، selectedFilter، providersWrapper وonMutated؛ [مصدر الملخص الخادمي](../../lib/app/features/catalog/brands/data/datasources/brand_stats_remote_data_source_impl.dart).

## 2. النسخ للإدخال السريع
- الهدف إعادة استخدام بيانات تصلح كسجل جديد، لا نسخ الهوية أو المعاملات والأرصدة والعلاقات غير القابلة لإعادة الاستخدام.
- نفّذ النسخ فقط حيث يوفر وقتاً حقيقياً، وبمحرر إضافة جديد يطلب القيم الفريدة والحقول غير المشتركة. جدول سياسة كل حقل في [duplicate_rules.md](duplicate_rules.md) إلزامي، مع صلاحية الإنشاء والتحقق الخادمي.
- استثنِ السجل المالي/المرحّل أو الفريد أو المرتبط بمصدر لا يمكن نسخه بأمان؛ اذكر السبب. المرجع: [CrudListConfig](../../lib/app/core/presentation/widgets/crud_list/crud_list_config.dart)، capabilities.duplicate وCrudFlowsConfig؛ اتبع عقد محرر الكيان.

## 3. إظهار وإخفاء الحقول والعناصر
- الهدف تخصيص واجهة متسقة عند وجود حاجة معتمدة (مثل إخفاء الماركة عبر الشاشات المعنية).
- السياسة مركزية، بنطاق إعداد متفق عليه؛ لا شروط إعداد محلية متناثرة. اختبر الإضافة والتعديل والفلاتر والبطاقات والعرض، وحفظ البيانات الموجودة. الإخفاء لا يمنح صلاحية ولا يلغي التحقق أو الحقول الإلزامية.
- إن لم تكن القدرة مطلوبة أو لم يوجد عقد إعداد، اكتب No وسببها؛ لا تنشئ إعداداً فردياً داخل feature. المركزية مؤجلة: [core_gaps](core_gaps.md).
- المرجع الحالي: [SystemSettingKey](../../lib/app/features/system_settings/domain/entity/system_setting_draft.dart) لا يحتوي سياسة إظهار حقول، و[BasicInfoBlock](../../lib/app/features/catalog/products/details/basic/presentation/sections/basic_info_block.dart) يركّب منتقي الماركة؛ [AppSettingsManager](../../lib/app/core/storage/shared_preferences/app_settings_manager.dart) يدير تفضيلات واجهة أخرى.

## 4. المسار وزر الرجوع
- الهدف شرح موقع المستخدم والانتقال إلى الأب أو الرجوع خطوة، بما يشمل فتح رابط مباشر.
- المسار إلزامي لكل شاشة متداخلة؛ اعرض اسم الأب الفعلي إن توفر وعناصر سابقة قابلة للتنقل؛ لا تكشف سجلاً غير مصرح. الصفحة الجذرية وحدها قد تستغني عنه إذا كان واضحاً من السياق.
- المطلوب المستقبلي زر رجوع صغير داخل AppBreadcrumb وتحكم مركزي بإظهاره وإظهار المسار، مع بديل رجوع آمن حال إخفائه. لا تنفّذه الآن: [الفجوة والمخاطر](core_gaps.md). لا تضف زر رجوع مكرراً في كل شاشة.
- المرجع: [AppBreadcrumb](../../lib/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart) و[CrudListConfig](../../lib/app/core/presentation/widgets/crud_list/crud_list_config.dart)؛ البناء حالياً عبر breadcrumb لكل config، مع GoRouter للتنقل والروابط المباشرة.

## 5. تبديل العرض داخل القائمة
- الهدف تبديل مجموعة بيانات/نوع عرض ذي معنى، لا تكرار شريط أدوات أو إنشاء محركين متوازيين.
- ضع اختيار العرض في أول شريط البحث والفلترة مع تسمية واضحة واختيار واحد دائماً. لكل عرض وBrief خمس خانات: (1) عنوان زر الإضافة، (2) نص البحث، (3) الفلاتر والترتيب، (4) الأعمدة/البطاقات، (5) إجراءات الصف والإضافة. افصل حالة العرض عن فلتر الحالة، وأعد ضبط الخيارات غير المتوافقة عند التبديل واحفظ deep link حين يدعمه المسار.
- استثنِ الشاشة ذات النوع الواحد؛ وضع Table/Card ليس تبويب بيانات. المرجع: [SalesUnitsTabSpec](../../lib/app/features/catalog/products/details/shared/sales_units/sales_units_tab_spec.dart)، [AppTabs](../../lib/app/core/presentation/widgets/app_tabs/app_tabs.dart) و[AppSwitch](../../lib/app/core/presentation/widgets/app_switch/app_switch.dart) وCrudSortConfig.optionsForQuery/optionsForState. فجوة العناوين والتكامل في [core_gaps](core_gaps.md).

## 6. طريقة عرض الفلاتر
- **بطاقات ملخص قابلة للنقر** بنمط BrandStatsBar وselectedFilter: للأبعاد ذات القيم الثابتة والقليلة مثل الحالة، نوع الحساب، ينطبق على ونوع الدفع. الحالة أصلية، ويُسمح بصف مصغّر ثانٍ لبعد إضافي فقط. أكثر من صفين أو أكثر من خمس قيم لبعد: لا تقرر ولا تنفّذ الزيادة قبل موافقة صاحب المشروع.
- كل بطاقة تفاعلية لها عدّاد حقيقي موثوق من الخادم لكل قيمة ضمن نطاق الصلاحيات؛ وضّح أثر الفلاتر الأخرى وأبقِ الإجمالي قابلاً للاستعادة. لا تُحسب من الصفحة المحمّلة، ولا تستخدم قيمة افتراضية أو تقديرية. إذا تعذر العد الموثوق فلا تعرض بطاقات هذا البعد وسجّل السبب في الـBrief. البطاقة الملخصة غير التفاعلية تخضع للبند 1.
- **فلتر حسب كيان موجود** (فرع، عملة، حساب، بنك...): استخدم CoreEntityPickerField<T>.fromSource مع EntityPickerSource المسجّل لدى مالك الكيان وفق [entity_picker.md](entity_picker.md). مرّر canRead من النطاق الحالي وbranchFilter/statusFilter/currencyFilter عند الحاجة؛ اجعل الاختيار بالمعرّف لا الاسم، ولا تسمح بإضافة كيان من فلتر.
- ضع المنتقي داخل filterControls في شريط البحث والفلترة وAppFieldWidth مناسب، قابلاً للمسح، واعرض اختياره كشريحة فعالة في activeFilters مع زر المسح؛ حافظ على تخطيط FilterBar المتجاوب. المرجع: [CostsScreen](../../lib/app/features/costs/presentation/costs_screen.dart) (العملة)، [CostsHistoryScreen](../../lib/app/features/costs/presentation/costs_history_screen.dart) (الهدف)؛ افحص المصدر والصلاحيات، فهما ليسا نموذجاً كاملاً للقوائم.
- إذا لم يناسب المنتقي شريط الفلترة، لا تشعّب الشاشة أو تخترع بديلاً؛ سجّل فجوة في [core_gaps](core_gaps.md)، واقترح أصغر عقد مثل compact واتبع core-change وCORE_CHANGELOG في commit مستقل. إذا اتسع النطاق أجّل الفلتر وأبلغ المالك.
- استخدم AppDateRangeField لحقل مدى واحد من/إلى مع اختصارات اليوم وهذا الشهر والشهر السابق. اربط الحدود باستعلام الخادم وأضف شريحة للمسح. الأنواع الأخرى تتطلب موافقة المالك. يبقى AppChipSelect وAppDropdownMenu خارج فلاتر القائمة.
- المرجع: [BrandStatsBar](../../lib/app/features/catalog/brands/presentation/widgets/brand_stats_bar.dart)، [CoreEntityPickerField](../../lib/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart)، [FilterBar](../../lib/app/core/presentation/widgets/app_filter_bar/filter_bar.dart).

## 7. دراسة الفلاتر والترتيب والإجراءات بحسب المجال
- لا تنسخ اختيارات الماركات إلى المستودعات والأموال. ادرس الفرع، العملة، الحالة، النوع، التاريخ وغيرها عندما توجد فعلاً في عقد البيانات وتفيد المستخدم. ادرس القيمة الافتراضية وترتيباً مستقراً ودلالته على الخادم وقيّد الاستعلام والصلاحيات.
- لكل شاشة حدّد تعديل/تفعيل/إيقاف/نسخ/فتح تفاصيل/حذف مشروط أو غير مدعوم، وفق الحالة والصلاحية الفعلية والنطاق. الحذف المدعوم يبقى ظاهراً ومعطلاً مع السبب عند منع سجل بعينه عبر canDelete؛ لا تعرض عملية لا يدعمها backend أصلاً.
- استثنِ الأفعال أو الفلاتر أو مفاتيح الترتيب التي لا معنى لها أو لا عقد لها؛ اكتب السبب بدلاً من زر وهمي. المرجع: [CrudFlowsConfig](../../lib/app/core/presentation/widgets/crud_list/crud_flows_config.dart)، CrudSortConfig، filterControls وactiveFilters في CrudListConfig، [عقد القدرات](screen_capabilities.md).

## 8. Brief والمراجعة قبل الكود
- كل شاشة مبنية على القالب، بما فيها القائمة الفرعية المستقلة، لها Brief مكتمل بجدول القدرات الثلاثي وبيانات/صلاحيات ومراجع فعلية وخطة اختبار. اعرضه على صاحب المشروع قبل Dart؛ القرارات التي وافق عليها صراحة لا تتطلب إعادة الموافقة، وعند شك مؤثر اسأل ولا تفترض.
- لا يعني عدم لزوم إحدى القدرات استثناءً من Brief أو من سلوك الوصول/الخطأ/الاستجابة. سجّل فجوة Core منفصلة دون بناء نظام موازٍ؛ [سجل الشاشات](screen_registry.md) و[AGENTS.md](../../AGENTS.md) حاكمان.
