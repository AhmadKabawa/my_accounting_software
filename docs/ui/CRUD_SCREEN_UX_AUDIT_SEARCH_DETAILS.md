# جرد البحث والتحديد والفرز والفلاتر والتفاصيل

[الجرد الرئيسي والسياق](CRUD_SCREEN_UX_AUDIT.md)

## 18. جرد البحث والتحديد والفرز والفلاتر والتفاصيل

### 18.1 نطاق الفحص وطريقة الحكم
تمت مراجعة شجرة الفرع `feat/product-line-ux-completion` (2,974 ملف Dart)، وملفات `*_list_config.dart` وعددها 40. ملفا `size_groups_data_list_config.dart` و`size_sizes_card_list_config.dart` مساعدان لبناء أقسام بيانات/بطاقات وليسا إعدادَي شاشة CRUD مستقلين. أضيفت شاشة المنتجات المنفصلة `products_screen.dart` لأنها لا تتبع تسمية `*_list_config.dart`.

تم تتبع:
- `CrudCapabilities` الافتراضية، و`CrudListScreen`، و`CrudDataSection`.
- تمرير البحث إلى `cubit.searchChanged`، وعقود `CrudSortConfig`.
- `filterControls` و`activeFilters` وحقول Query ذات الصلة.
- `bulkSelection` ووجود `CrudBulkConfig` أو `extraBulkActions`.
- `onRowTap` و`extraRowActions` ومسارات التفاصيل/السياقات التابعة حيث ظهرت.

### 18.2 البحث والفرز
| الوظيفة | النتيجة |
|---|---|
| البحث | كل إعدادات القوائم المستقلة التي تمت مراجعتها توفر `searchHintKey`، والافتراضي في `CrudCapabilities` هو `showSearch: true`. شاشة المنتجات توفر البحث أيضاً عبر `FilterBar` الخاص بها. |
| استثناء البحث | `CashboxCurrenciesListConfig` يضبط `showSearch: false` صراحةً. القائمة فرعية ومقيدة بصندوق نقدي محدد؛ هذا مقبول إذا كان عدد العملات صغيراً، لكنه يصبح قصوراً إذا كبرت القائمة. |
| ربط البحث | `CrudListScreen` يمرر `cubit.searchChanged` إلى `FilterBar`، و`PagedListCubit.searchChanged` يحدّث Query عبر `withSearch`. هذا يثبت الربط في طبقة الواجهة المشتركة؛ لا يعني أن كل مستودع/استعلام خادمي خضع لاختبار تكاملي مستقل في هذه الجولة. |
| الفرز | كل إعداد شاشة مستقل تمت مراجعته يعرّف `CrudSortConfig`، والمنتجات تعرّفها في `products_screen.dart`. الحقول المتاحة تختلف حسب المجال، كما يختلف دعم تعدد معايير الفرز وحدّها؛ وهذا اختلاف مقبول ما دامت الحقول قابلة للفرز فعلاً في الاستعلام. |

### 18.3 جرد الفلاتر حسب الشاشة
| الشاشة | الفلاتر الظاهرة أو المتاحة | التقييم |
|---|---|---|
| Products | Product Type، Brand، Status (Draft/Published/Archived) | تغطية أساسية جيدة؛ البحث يغطي الاسم/المعرف بحسب تنفيذ الاستعلام. |
| Age Groups | Status | مناسب مبدئياً لقائمة مرجعية صغيرة؛ لا حاجة لفلاتر إضافية دون حجم/حقل مجال واضح. |
| Attributes | Status، Data Type، Filterable/Not Filterable | تغطية جيدة ومتصلة بطبيعة الكيان. |
| Brands | Status | بسيط؛ لا تضف فلاتر افتراضية إلا إذا كان هناك حقل مستخدم بكثرة مثل تصنيف/بلد أو نطاق، ويكون مدعوماً بالـQuery. |
| Care Instructions | Status، Care Type | مناسب. |
| Categories | Status، Level (Roots/Leaves)، Usage (with/without products) | تغطية قوية وتناسب الشجرة والتصنيف. |
| Collections | Schedule (Upcoming/Ongoing/Ended) | مناسب؛ التاريخ هو جوهر حالة المجموعة. |
| Colors | Status | بسيط ومقبول لقائمة مرجعية؛ البحث والفرز يغطيان الباقي حالياً. |
| Countries | Status | كافٍ عادةً لقائمة مرجعية صغيرة. |
| Fabric Types | Status، Fabric Category | مناسب. |
| Genders | Status | مناسب لقائمة مرجعية صغيرة. |
| Materials | Status، Material Type | مناسب. |
| Option Sets | Status | مناسب، مع فتح خيارات المجموعة عبر النقر على الصف. |
| Product Types | Status | بسيط؛ لا دليل في Query الحالي على مرشح مجال إضافي يستلزم إظهاره. |
| Seasons | Status، Season Type | مناسب؛ التواريخ متاحة للفرز/البحث حسب تصميم القائمة. |
| Size Systems | Status | مناسب. |
| Size Groups | Status، Gender | مناسب لنطاق المجموعة. |
| Sizes | Status | مناسب؛ عدد المنتجات ظاهر كبيان وليس مرشحاً حالياً. |
| Sports | Status | بسيط؛ إضافة تصنيف رياضي غير مطلوبة ما لم يكن له حقل Query معتمد. |
| Tags | Status | بسيط ومقبول. |
| Units | Status، Unit Type | مناسب. |
| Costs History | Date From/Date To | فلترة زمنية مناسبة لسجل تاريخي؛ النقر على الصف يفتح سياق مهمة تكلفة المنتج/المتغير عند توافره. |
| Product Costs | Currency | مناسب للعرض حسب العملة؛ البحث والفرز يكملان الاستخدام. |
| Balances | Currency، Branch، Tabs for Accounts/Parties | تغطية جيدة. |
| Banks | Status عبر بطاقات الإحصاءات القابلة للاختيار؛ لا توجد `filterControls` منفصلة | ليست بلا فلترة؛ لكن التحكم بالحالة يعتمد على الإحصاءات لا زر الفلاتر. |
| Bank Accounts | Currency عبر FilterBar، وStatus عبر إحصاءات البنك | مناسب للحسابات البنكية. |
| Cashboxes | Branch، Currency، Status | تغطية جيدة. |
| Cashbox Currencies | لا توجد `filterControls` ولا `activeFilters`، والبحث مخفي | مقبول فقط لقائمة فرعية صغيرة داخل صندوق واحد؛ أضف Status filter إذا كان عدد العملات كبيراً أو تتكرر حالات التفعيل. |
| Finance Master | Status، Applies To، Payment Type عبر مجموعات الإحصاءات القابلة للاختيار | تغطية موجودة رغم أن `filterControls` فارغة؛ راجع وضوح كون بطاقات الإحصاءات نفسها أدوات فلترة. |
| Currencies | Status، Country | مناسب. |
| Exchange Rates | From Currency، To Currency، Source، Approval، Date From/To | تغطية قوية ومناسبة لطبيعة سجل أسعار الصرف. |
| Financial Accounts | Status، Account Type (Cash/Bank) عبر مجموعتي إحصاءات | تغطية موجودة رغم `filterControls` الفارغة؛ راجع وضوح التحكم كفلاتر. |
| Branches | Status | مناسب غالباً؛ النقر على الصف يفتح سياق الفرع/تفاصيله. |
| Warehouses | Status، Warehouse Type عند عرض كل المستودعات | مناسب؛ عند الدخول من فرع محدد يُحذف مرشح النوع لأن النطاق معروف. |
| Parties | Status، Balance (Owes/Owed)؛ ونوع الطرف يحدد نطاق الشاشة | مناسب. |
| Price Lists | Show Merged، Type، Status | مناسب للحقول الموجودة في Query. |
| Price Rules | Price List، Status (Draft/Active/Disabled) | مناسب للحقول الموجودة في Query. |
| Print Templates | Kind، Status، Source (Built-in/Custom) | تغطية جيدة. |
| Purchase Invoices | Document Status، Payment Status، Branch، Date From/To | توجد فجوة مؤكدة: Query يدعم `supplierId` ويدخله ضمن `hasActiveFilters`، لكن `purchase_invoice_filters.dart` لا يعرض مرشح المورد ولا ينشئ له Active Filter chip. |

### 18.4 سجل التحديد الجماعي والإجراءات
الافتراضي في `CrudCapabilities` هو `bulkSelection: true`. في `CrudListScreen` يظهر تبديل وضع التحديد إذا كانت القدرة مفعلة، لكن `_bulkActions` يرجع قائمة فارغة عندما تكون `config.bulk == null`. لذلك يجب ألا نعتبر وجود checkboxes وحده دليلاً على وجود عملية جماعية نافعة.

**التحديد الجماعي مفعّل ومعرّف له تنفيذ جماعي:**
- Attributes، Brands، Categories، Colors، Countries، Fabric Types، Genders، Materials، Product Types.
- Size Groups، Sizes، Size Systems، Sports، Tags، Units.
- Parties، Print Templates.
- Products: يستخدم `extraBulkActions` بدلاً من `CrudBulkConfig` القياسي، ولذلك لديه إجراء جماعي مخصص.

**التحديد الجماعي معطّل صراحةً:**
- Age Groups، Care Instructions، Collections، Option Sets، Seasons.
- Costs History، Product Costs، Balances.
- Bank Accounts، Banks، Cashbox Currencies، Cashboxes، Finance Master، Currencies، Exchange Rates، Financial Accounts.
- Branches، Warehouses، Purchase Invoices.

هذه قرارات مقبولة مبدئياً عندما تكون القائمة مرجعية/فرعية أو يكون التغيير الجماعي خطراً أو غير معرف. يجب ألا نفعّل التحديد لمجرد توحيد الواجهة.

<badge color="danger">مخالفتان مؤكّدتان</badge>

| الشاشة | دليل الكود | المشكلة | القرار المقترح |
|---|---|---|---|
| Price Lists | `price_lists_list_config.dart` لا يحدد `bulkSelection` ولا يعرّف `bulk` أو `extraBulkActions`؛ الافتراضي يبقي التحديد مفعلاً | يمكن فتح وضع التحديد دون وجود إجراءات جماعية | إما تعطيل `bulkSelection` صراحةً، أو تنفيذ إجراءات جماعية حقيقية مع تأكيد وصلاحيات ونتيجة جزئية. |
| Price Rules | `price_rules_list_config.dart` يحدد `duplicate: false` فقط، فيبقى `bulkSelection` الافتراضي مفعلاً، ولا يوجد `bulk` أو `extraBulkActions` | نفس التعارض بين إتاحة التحديد وعدم وجود إجراءات جماعية | تعطيل التحديد صراحةً إلى أن تتوفر عمليات جماعية مدعومة وآمنة. |

### 18.5 التفاصيل وفتح السجل
تم العثور على ربط صريح للنقر على الصف أو فتح سياق تابع في:
- Products: فتح تفاصيل المنتج من `products_data_section.dart`.
- Option Sets: فتح خيارات مجموعة الخيارات.
- Size Systems: فتح مجموعات نظام المقاسات.
- Costs History: فتح مهمة تكلفة المنتج/المتغير عند وجود product/variant scope.
- Branches: فتح تفاصيل/سياق الفرع عند توفر السياق.
- Banks: فتح حسابات البنك عند توفر صلاحية القراءة.
- Cashboxes: فتح حسابات الصندوق/عملاته.
- Purchase Invoices: فتح مسار تفاصيل الفاتورة.

في بقية القوائم، وجود `showRowActions` أو `CrudFlowsConfig` يثبت وجود إجراءات صف/تحرير بحسب الإعداد، لكنه لا يثبت وجود صفحة تفاصيل مستقلة. لا ينبغي إضافة صفحة تفاصيل لكل كيان تلقائياً؛ أضفها عندما توجد معلومات/علاقات/سجل عمليات لا يتسع لها محرر التعديل.

### 18.6 قرارات الفلاتر: ما الذي يحتاج إضافة؟
1. **إضافة مؤكدة:** Purchase Invoices — إظهار Supplier picker وربطه بـ`supplierId` وإضافة chip قابلة للإزالة؛ الحقل موجود بالفعل في Query و`hasActiveFilters`.
2. **مراجعة مشروطة:** Cashbox Currencies — لا بحث ولا فلاتر. أبقِها بسيطة إن كانت قائمة قصيرة داخل صندوق واحد؛ أضف Status فقط إذا كان الحجم الفعلي يبرر ذلك.
3. **تحسين وضوح لا إضافة منطق:** Banks، Finance Master، Financial Accounts — بعض الفلاتر تتم عبر بطاقات الإحصاءات وليس لوحة الفلاتر. وضّح للمستخدم أنها قابلة للاختيار واحتفظ بـactive chips كما هو الحال الآن.
4. **لا تضف مرشحات status/type مكررة** إلى كل القوائم لمجرد الاتساق. القوائم المرجعية الصغيرة التي تملك Search + Sort ومرشح حالة واحد قد تكون كافية.
5. **لا تضف مرشحاً إلا إذا** كان له حقل في Query، وتغيير فعلي في نتيجة الاستعلام، وActive Filter chip قابلة للإزالة، وClear All يعيده للوضع الافتراضي، واختبار يثبت ذلك.
6. **الحقول التي تظهر في Query ولا تظهر في FilterBar** يجب مراجعتها صراحةً؛ supplierId في فواتير الشراء هو مثال مؤكد. لا تعتبر وجود الحقل في Query وحده دليلاً على أن المستخدم يستطيع استعماله.

### 18.7 الاختبارات وحدود التحقق
- `PagedListCubit` يختبر/ينفذ تغيير البحث عبر `withSearch` في الطبقة المشتركة.
- `app_filter_bar_test.dart` يغطي البحث، إزالة search chip، Clear All، الفلاتر، الفرز المفرد والمتعدد، responsive sheets.
- `crud_list_screen_test.dart` يغطي قدرات القائمة، إجراءات bulk القياسية والإضافية، وإخفاء بعض عناصر toolbar.
- `crud_list_config_test.dart` يثبت أن البحث والتحديد مفعّلان افتراضياً.
- `crud_list_screens_matrix_test.dart` يحتوي في هذا الفرع اختبارات responsive لشاشتي Brands وColors فقط، وليس مصفوفة لكل القوائم.

لم تُشغّل اختبارات Flutter في هذه الجولة. كما لم يُنفذ اختبار تكاملي لكل Query/Repository يثبت أن كل مرشح يغير نتيجة الخادم؛ تم التحقق من إعدادات الواجهة وحقول Query حيث أمكن.

### 18.8 خلاصة القرار
- البحث والفرز موحدان في طبقة CRUD المشتركة، مع استثناء بحث مقصود/يحتاج تبريراً في Cashbox Currencies.
- الفلاتر ليست غائبة عن الشاشات التي تملك مجموعات إحصاءات قابلة للاختيار؛ يجب احتساب هذه المجموعات كمرشحات فعلية.
- توجد مخالفتان مؤكدتان في إعداد التحديد الجماعي: Price Lists وPrice Rules.
- توجد فجوة مرشح مؤكدة في Purchase Invoices: supplierId موجود في Query لكنه غير متاح في controls/chips.
- بقية الفلاتر متفاوتة حسب المجال؛ لا يوجد مبرر لإضافة كل الأنواع إلى كل الشاشات.
- تفاصيل السجل موجودة صراحةً في الشاشات المذكورة أعلاه؛ لا يوجد دليل بعد على أن كل كيان يحتاج صفحة تفاصيل منفصلة.
