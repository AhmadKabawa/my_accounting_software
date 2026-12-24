# جرد ومراجعة UX لشاشات CRUD وغير CRUD

> النطاق: الفرع `feat/product-line-ux-completion`، المستودع `AhmadKabawa/my_accounting_software`. الجرد مبني على `docs/ui/screen_registry.md` ومراجعة العقود المشتركة وعينات التنفيذ (Brands وProducts). هذا تدقيق مصدر/معمارية؛ لا أدّعي اختبار كل شاشة بصرياً على كل جهاز. أي نقطة لا يثبتها المصدر موسومة «غير محسوم» لا «موجود».

## 1. الخلاصة التنفيذية

- سجل المشروع يحتوي **37 شاشة CRUD** مصنفة في سجل الشاشات. المرجع الإلزامي لها `CrudListScreen + CrudListConfig + CrudDataSection`؛ لا نحتاج قالب قائمة موازياً.
- توجد **35 وجهة/قطعة مسجلة غير CRUD**: تفاصيل، مستندات، تقارير، إعدادات، معالجات، وجداول مضمّنة. لا تُجبر على CRUD؛ وحّد الأجزاء المشتركة فقط.
- Brands مثال CRUD قريب من القالب المرجعي: محرك موحد، أعمدة، حالة، Card/Grid، عمليات صفية وجماعية، محرر `CrudEditorDialog`. Products يستخدم المحرك لكنه يملك رحلة وإعدادات أكثر تخصصاً؛ لا ينبغي نسخ قدراته إلى بقية الشاشات.
- اختلاف المظهر ليس دليلاً وحده على خلل: يجب توحيد الهيكل والتفاعل، مع السماح باختلاف البيانات والعمليات التي يبررها عقد الشاشة.
- **حالة التدقيق:** المحرك المشترك «موجود»؛ التزام كل شاشة بكل تفصيل من تفاصيل القالب «غير محسوم» حتى مراجعة إعدادها ومحررها واختبارها بصرياً. لا توجد نتيجة «جيد» أو «مخالف» شاملة لكل شاشة دون هذا الإثبات.

## 2. مقياس التقييم

| التقييم | المعيار |
|---|---|
| موجود | السلوك/المكوّن موجود في المصدر ومربوط بعقد فعلي. |
| غير موجود | مطلوب وفق نوع الشاشة ولا يوجد تنفيذ أو بديل موثق. |
| ضعيف | موجود لكنه ناقص، غير واضح، مكرر، أو لا يتكيف مع الجهاز/الحالة. |
| جيد | يحقق المهمة بوضوح، يستعمل Core، يدعم الصلاحيات والحالات والاستجابة، وله اختبار. |
| مخالف | يتجاوز قاعدة إلزامية (مثلاً CRUD تقليدي خارج CrudListScreen، محرر مستقل، أو صلاحية شكلية فقط). |
| غير محسوم | لم يتوفر دليل كافٍ؛ يلزم فحص ملف التنفيذ أو تشغيل الشاشة. |

كل نتيجة تفصيلية يجب أن تذكر: دليل الملف/السطر، الأثر على المستخدم، أولوية P0–P3، الإجراء، وحالة التحقق. لا تساوِ بين «غير محسوم» و«غير موجود».

## 3. المستخدمون والقرارات التي تتغير حسب الدور

| الدور الوظيفي المقترح للتحقق منه | المهمة الأساسية | ما يظهر في أعلى القائمة |
|---|---|---|
| مالك/مدير المنشأة | نظرة تشغيلية وصلاحيات وإعدادات | مؤشرات إجمالية ذات قرار أو تنبيه؛ لا تكرر أرقاماً لا تقود لإجراء. |
| محاسب | مراجعة السجلات والأرصدة والفترات | مؤشرات مالية/حالة ترحيل فقط إن كانت متاحة ومصرحاً بها. |
| مسؤول مخزون | المنتجات والكميات والمستودعات | نقص/نفاد/تغطية مخزون إذا كان لها استعلام موثوق. |
| مشتريات/مبيعات | مستندات الأطراف والأسعار والطلبات | حالات العمل المفتوحة والمتأخرة المرتبطة بالمهمة. |
| مدير فرع/مشغل | بيانات الفرع والعمليات المسموحة | مؤشرات الفرع الحالي فقط. |

هذه شرائح عمل للتحقق وليست ادعاءً بأن RBAC الحالي يعرّف كل دور حرفياً. مصدر الحقيقة هو AccessSnapshot وصلاحيات الميزة ونطاق الفرع/المستودع. لا تعرض بطاقة أو قيمة إذا لم تسمح صلاحية العرض؛ ولا تستخدم إخفاء الزر بديلاً عن حماية الخادم.

## 4. القالب القياسي المقترح لقوائم CRUD

1. **Header:** عنوان واضح، breadcrumb عند وجود سياق متداخل، وصف قصير عند الحاجة، عدد النتائج، وإجراء إضافة أساسي واحد ظاهر وفق الصلاحية.
2. **Stats:** Widget مشتركة واحدة ذات إعداد/بيانات مختلفة لكل شاشة. تظهر فقط عند وجود رقمين مفيدين على الأقل غير إجمالي القائمة، مصدرهما خادمي دقيق بلا N+1، وكل بطاقة قابلة للنقر تطبق فلتر القائمة فعلاً. الحد الافتراضي 3–4 بطاقات؛ لا تملأ المساحة بمؤشرات شكلية.
3. **Toolbar:** بحث واحد، فلاتر مرتبطة بعقد الاستعلام، فرز متزامن مع رؤوس الجدول، تبديل العرض عند وجود renderers فعلية، تحديث عند دعم الشاشة. اعرض الفلاتر النشطة مع إزالة فردية و«مسح الكل».
4. **Data:** جدول سطح مكتب، بطاقات هاتف، وشبكة فقط عندما تكون المقارنة البصرية مفيدة ولها Grid renderer. لا تعرض زر تبديل لوضع غير مدعوم.
5. **Selection/actions:** التحديد للصفحة الحالية افتراضياً. «تحديد الكل» يجب أن يوضح هل يعني الصفحة أم كل النتائج المطابقة؛ لا توحّد السلوكين بصمت. حد الدفعة المقترح ≤50، مع نتيجة جزئية وأسباب لكل سجل.
6. **States:** تحميل أولي، تحديث مع الاحتفاظ بالبيانات، خطأ مع إعادة محاولة آمنة، فارغ أولي، لا نتائج بعد الفلترة، منع صلاحية، تعطيل/حفظ، وقيم ناقصة.
7. **Responsive:** الهاتف لا يعرض جدولاً مضغوطاً؛ استخدم بطاقات مرتبة حسب الأولوية. الإحصاءات بطاقتان في الصف فقط إذا بقي النص والرقم مقروءين، وإلا بطاقة بعرض كامل/تمرير أفقي محدود. Tablet يعيد توزيع الأعمدة بحسب عرض الحاوية، لا عرض الجهاز فقط.
8. **Page size:** القيمة الافتراضية المقترحة 25، والخيارات 10/25/50/100 إن دعم المصدر الخادمي ذلك. احفظ الاختيار في حالة الشاشة، وأعد الصفحة إلى الأولى عند تغيير الحجم/الفلتر. لا تجلب كل السجلات لعرضها.
9. **Filters:** اجعل الحالة/النوع/الفترة/الفرع ظاهرة فقط إذا كانت شائعة ومهمة. ضع الفلاتر الثانوية في لوحة متقدمة؛ استخدم نطاق تاريخ واضحاً (من/إلى) مع اختصارات فترة فقط عند وجود معنى محاسبي. تجنب قائمة «نوع التصفية» عامة أو خيارات لا تغير query فعلياً.

## 5. معيار محرر الإضافة والتعديل

- محرر واحد للكيان، يستدعى من القائمة والتفاصيل والإضافة السريعة؛ lifecycle موحد عبر `EntityEditor` أو محول `CrudEditorDialog` الحالي.
- عنوان يميز إضافة/تعديل/نسخ، وسياق واضح (فرع/عملة/كيان أب) عند الحاجة.
- حقول مجمعة إلى أقسام ذات عناوين تفسيرية؛ لا تكرر الشرح في كل حقل. أضف helper text للحقل غير البديهي أو ذي أثر مالي/مخزني، مع مثال/وحدة عند الحاجة.
- ترتيب الحقول حسب سير العمل، عرض مناسب لنوع الحقل، keyboard/focus منطقي، RTL/LTR، وحقول lookup موحدة.
- تحقق محلي وخادمي، أخطاء بجانب الحقول، حفظ معطل أثناء الطلب، منع الإغلاق عند التغييرات غير المحفوظة، واستعادة القيم الأصلية فعلياً.
- المقارنة Dirty تشمل switches والصور والقوائم والاختيارات لا النصوص فقط. لا تعتبر نجاحاً قبل استجابة حفظ دائمة؛ احتفظ بالمدخلات عند الفشل.
- لا تستخدم محرراً جديداً لمجرد اختلاف شكل الشاشة؛ الاستثناء فقط للمستند/المعالج متعدد الخطوات مع سبب موثق.

## 6. جرد شاشات CRUD — 37

| الشاشة/الملف | الحالة الأولية | ما يجب تدقيقه في الإعداد والمحرر |
|---|---|---|
| `catalog/age_groups/age_groups_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | فلاتر المدى، استيراد JSON، bulk، محرر المدى |
| `catalog/attributes/attributes_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | إحصاءات/lookup، نوع الخاصية ووحدة القياس، محرر الحقول |
| `catalog/brands/brands_screen.dart` | مرجع جيد مبدئي | الإحصاءات، الهوية/الشعار، slug، الحالات والعمليات الجماعية |
| `catalog/care_instructions/care_instructions_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | وصف التعليمات، الترجمة، حالات الاستخدام |
| `catalog/categories/categories_list_page.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | التسلسل الهرمي، اختيار الأب، عرض الهاتف |
| `catalog/collections/collections_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | التواريخ/الموسم/الحالة حسب العقد |
| `catalog/colors/colors_screen.dart` | مرجع جيد مبدئي | عرض اللون، البحث/الفرز، محرر اللون والتباين |
| `catalog/countries/countries_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | البحث والرموز والاختيار من القوائم |
| `catalog/fabric_types/fabric_types_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | خصائص النوع وشرح الحقول |
| `catalog/genders/genders_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | المصطلحات والحقول المحلية |
| `catalog/materials/materials_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | الوصف والخصائص والحقول التابعة |
| `catalog/option_sets/option_sets_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | مجموعة الخيارات وقيمها/ترتيبها |
| `catalog/product_types/product_types_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | ربط السمات، صلاحيات التفاصيل، المحرر |
| `catalog/products/products_screen.dart` | محرك CRUD مع تخصيصات موثقة | ProductLine، الفلاتر، إحصاءات الكتالوج، quick setup، صلاحيات الصف |
| `catalog/seasons/seasons_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | نطاق الموسم والتواريخ والفلترة |
| `catalog/size_systems/groups/size_groups_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | علاقة النظام/المجموعة ومحرر المجموعة |
| `catalog/size_systems/sizes/sizes_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | ترتيب/مجموعة المقاسات وعرض الهاتف |
| `catalog/size_systems/systems/size_systems_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | ربط المجموعات والاعتماديات |
| `catalog/sports/sports_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | الاسم/الترجمة والحالة |
| `catalog/tags/tags_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | ألوان/تسميات/تصفية الاستخدام |
| `catalog/units/units_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | رمز الوحدة والدقة والتحويلات |
| `costs/costs_screen.dart` | محرك CRUD متخصص | تجميع ProductLine، القيود المالية، محرر التكلفة |
| `finance/banks/banks_page.dart` | CRUD مع Brief قائم | بطاقات counts، الحسابات التابعة، الصلاحيات |
| `finance/cashboxes/cashboxes_page.dart` | CRUD مع Brief قائم | العملة والفرع، حالة الصندوق، المحرر |
| `finance/banks/bank_accounts_page.dart` | CRUD تابع للأب | breadcrumb، نطاق البنك، اختيار العملة |
| `finance/cashboxes/cashbox_currencies_page.dart` | CRUD تابع للأب | سياق الصندوق، القيود التاريخية، اختيار العملة |
| `finance/categories_reasons/finance_master.dart` | CRUD حسب query | تبديل النوع، أعمدة النوع، counts والفلاتر |
| `finance/currencies/currencies_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | البلد/الرمز/الدقة، quick create، الحالة |
| `finance/exchange_rates/exchange_rates_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | التاريخ/العملة/الاتجاه، ترتيب زمني واضح |
| `finance/financial_accounts/financial_accounts_page.dart` | CRUD مع Brief قائم | نوع الحساب والحقول الشرطية والصلاحية |
| `org/org_screen.dart` | CRUD ضمن هيكل تنظيمي | الفرع الحالي، إنشاء/اختيار الفرع، الانتقال للتفاصيل |
| `org/branch_warehouses_page.dart` | CRUD تابع للفرع | سياق الفرع، مستودعاته، منع الوصول خارج النطاق |
| `org/central_warehouses_page.dart` | CRUD بصلاحية خاصة | المستودعات غير المسندة، شرح منع الإسناد |
| `parties/party_list_page.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | دور الطرف، الرصيد/الهوية، البحث والتصفية |
| `pricing/price_lists/price_lists_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | صلاحية السعر، العملة، الفترة |
| `pricing/price_rules/price_rules_screen.dart` | محرك CRUD مسجل؛ التفاصيل غير محسومة | الهدف/الشروط/الأولوية وشرح المحرر |
| `print_templates/print_templates_management_screen.dart` | CRUD متخصص | معاينة، حالة القالب، الانتقال للمحرر البصري |

> المسارات أعلاه مختصرة لسهولة القراءة؛ المسار الكامل موجود في `docs/ui/screen_registry.md`. «مرجع جيد مبدئي» لا يعني اجتياز اختبار بصري كامل.

## 7. الشاشات غير CRUD — التجميع المقترح

| المجموعة | الشاشات/المكونات المسجلة | القرار |
|---|---|---|
| وصول وهوية | login, signup, forgot/reset password, force change, select branch, access denied, profile, onboarding, splash | تبقى تدفقات مستقلة؛ توحيد AuthPageScaffold والحالات والحقول لا تحويلها إلى CRUD. |
| تفاصيل كيانات | product details, product type details, party details, branch details, product task | DetailPageTemplate/sections مشتركة؛ كل صفحة تحتفظ بسياقها وتبويباتها. |
| مستندات | purchase invoice details، purchase invoices index | محرر/قراءة مستند مستقلان؛ الأسطر والمجاميع ودورة الحالة ليست CRUD سجل بسيط. |
| تقارير/قراءات | home dashboard، catalog hub، costs history، finance balances، price alerts | قوالب تقرير/قائمة قراءة؛ لا عمليات حذف أو تحديد جماعي لمجرد تشابه الجدول. |
| إعدادات | system settings، print settings | SettingsPageTemplate/sections؛ شرح أثر السياسة وتأكيد التغيير. |
| محرر بصري/معالج | print template editor، product wizard، quick setup | مسارات عمل مستقلة؛ توحيد شريط الإجراءات والحفظ/dirty state فقط. |
| جداول مضمّنة | product type links، sales units، pricing overview/rules/quantity، cost impact preview | مكونات داخل التفاصيل/الحوار؛ توحيد الجدول والهوامش والحالات دون رأس صفحة CRUD. |

## 8. قرار التوحيد والمكوّنات

- **قائمة CRUD:** مكوّن Core واحد موجود بالفعل؛ جميع القوائم التقليدية يجب أن تستخدمه. لا ننشئ `CrudPageV2` أو toolbar بديل.
- **الإحصاءات:** Widget واحدة مشتركة قائمة على `ListStatsBar/StatItem` مع تعريفات لكل ميزة؛ لا ندمج منطق البيانات داخل widget. 2-up للهاتف فقط إذا كانت البطاقة قصيرة وقابلة للقراءة.
- **ProductLine:** مكوّن مجال/عرض موحد مستقل لتمثيل المنتج ومتغيراته في الجدول/البطاقة/الشبكة/سطر المستند، وليس بديلاً لمحرك CRUD.
- **المحررات:** lifecycle موحد؛ حقول وأقسام خاصة بالكيان. ترحيل الديون القديمة تدريجي وليس إعادة كتابة شاملة.
- **الفلاتر والاختيار:** عقد موحد في toolbar؛ التحديد الحالي للصفحة واضح، وتحديد النتائج كلها إجراء منفصل مؤكد. لا تضف «تحديد الكل» إذا لم توجد عملية جماعية مفيدة.
- **غير CRUD:** تجمع في عائلات layout وstates وactions، لا في قالب واحد قسري.

## 9. أولويات الإغلاق

1. **P0:** تدقيق صلاحيات العرض/التعديل والحذف ونطاق الفرع/المستودع، وعدم إظهار قياسات غير مصرح بها.
2. **P1:** فحص جميع الـ37 config لتحديد المخالفات الفعلية: محرك CRUD، أوضاع العرض، عدد العناصر، الفلاتر، stats، selection، حالات البيانات.
3. **P1:** جرد المحررات الـ37 المرتبطة وتقييم lifecycle، الشرح، validation، dirty/busy، وحقول lookup.
4. **P2:** التحقق على 360/600/900/1200px وRTL/LTR والثيمين، مع قياس overflow وترتيب المحتوى لا الشكل فقط.
5. **P2:** توحيد widget الإحصاءات وتوثيق قواعد 2-up على الهاتف، دون إضافة بطاقات غير مفيدة.
6. **P3:** إزالة التكرار البصري والـlegacy slots بعد إثبات عدم وجود مستهلكين.

## 10. حدود التحقق

المصدر المرجعي للتصنيف هو `docs/ui/screen_registry.md`، والعقود هي `AGENTS.md`, `screen_type_decision.md`, `new_crud_feature_recipe.md`, `editors.md` و`lists_and_crud.md`. راجع الملفات الفعلية واختبارات كل شاشة قبل تحويل «غير محسوم» إلى حكم نهائي. لم تُشغّل Flutter tests أو screenshots ضمن هذا التدقيق؛ لذلك لا توجد ادعاءات نجاح runtime.


---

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
3. **Bank filters:** `banks_list_config.dart` يصرح بـ`filterControls: (_) => const []` بينما يمرر `bankActiveFilters`. هذا يستحق فحصاً: قد تكون chips ناتجة عن state/مصدر آخر، لكن لا تظهر controls لإضافة الفلتر من هذا الموضع.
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

## 12. جرد محررات الكيانات — ما ثبت من المصدر

### 12.1 العقد المشترك

الملف `docs/ui/editors.md` يقرر lifecycle موحداً:
- `EntityEditor + EntityEditorConfig` للمحررات الجديدة أو `CrudEditorDialog + CrudEditorFields` للمحررات المتوافقة.
- `AppFormDialog` غلاف عرض وليس lifecycle مستقلاً.
- `FormSection`, `FormFieldRow`, `AppFieldWidth` لتنظيم الحقول.
- Dirty state يشمل non-text، busy يمنع الإغلاق/الإرسال المتكرر، أخطاء backend تبقى مع المدخلات، وإعادة المحاولة لا تعيد عملية غير آمنة.
- محرر مستقل لمستند متعدد الأسطر/المجاميع مسموح إذا كان فعلاً composite document، وليس لمجرد اختلاف بصري.

### 12.2 عينة فحص ملفات فعلية

| المحرر | التنفيذ المثبت | الحكم |
|---|---|---|
| Brand | `CrudEditorDialog`، `extraDirty` لحالة active، حقول مفصولة إلى Identity/Logo/Details sections | متوافق مع lifecycle؛ افحص helper text للشعار والوصف وslug بصرياً |
| Color | `CrudEditorDialog` | lifecycle موحد؛ نحتاج فحص الحقول الفعلية، التباين والمعاينة |
| Financial account | `EntityEditor`، `isDirty` بمقارنة snapshot، `EntityEditorOutcome`، `FormSection` | متوافق مع العقد؛ افحص الحقول الشرطية بحسب نوع الحساب |
| Bank | `EntityEditor`، `FormSection`, `FormFieldRow`, `AppFieldWidth`، inline hint لرمز البنك | مرجع جيد لشرح حقل غير بديهي |
| Cost | يستخدم `showAppFormDialog` و`AppFormDialog` مباشرة | دين تقني موثق في editors.md؛ لا يعتبر المعيار الجديد، يحتاج ترحيل lifecycle لاحقاً |
| Party | sections مشتركة لبيانات الطرف/الشركة، صفوف هاتف وWhatsApp، widths | تقسيم جيد مبدئياً؛ افحص helper text والحقول حسب الدور والصلاحيات |

### 12.3 ما لا يمكن استنتاجه بعد

لم يُفحص كل محرر من الـ155 ملفاً؛ الرقم يشمل launchers, labels, helpers, field sections, editor dialogs ومحررات فرعية وليس 155 محرراً مستقلاً. الجرد الصحيح يكون على مستوى **كيان + نقطة إطلاق** لا بعدّ الملفات. العناصر التالية تحتاج فحصاً لكل كيان: حقول create مقابل edit، الحقول المطلوبة، helper text، lookup، conditional fields، validation، duplicate seed، dirty state، busy/close guard، صلاحيات الحفظ، وماذا يحدث بعد النجاح.

### 12.4 خريطة المحررات ذات الأولوية

| المجموعة | نقاط التدقيق |
|---|---|
| كتالوج أساسي | Brands, Colors, Categories, Product Types, Attributes, Option Sets: التبعية، الترجمة، الخيارات، الصور/الألوان |
| مقاسات | Size Systems, Groups, Sizes: parent scope، ترتيب المقاسات، حدود المدى |
| مالية | Banks, Bank Accounts, Cashboxes, Cashbox Currencies, Financial Accounts, Currencies, Exchange Rates: العملة، الفرع، النوع، precision، التواريخ، صلاحيات العرض/التعديل |
| تنظيم | Branch, Warehouse: نطاق الفرع، المستودع المركزي، صلاحيات الإسناد |
| أطراف | Party, Address, Supplier Note, Party Role: الحقول حسب الدور، العناوين، الخصوصية، الخطوة التالية |
| تسعير وتكاليف | Price List, Price Rule, Cost: شروط/تواريخ/عملة/دقة، تحذير أثر السعر |
| قوالب الطباعة | Print Template: محرر بصري مستقل، لا يُجبر على EntityEditor البسيط |

## 13. تفاصيل الفلاتر والاختيار والصفحات

### 13.1 معيار الفلتر

لكل عنصر في `filterControls` يجب تسجيل:
- نوعه: بحث نصي، حالة، نوع، parent/branch، currency، date range، lookup متعدد.
- هل يغير query الخادمي فعلاً؟ وهل ينعكس في `activeFilters`؟
- هل يمكن إزالة فلتر واحد؟ وهل Clear All يعيد query والصفحة والترتيب؟
- هل يتعايش مع البحث والفرز؟ وهل يحتفظ بقيمة عند الرجوع من التفاصيل؟
- هل يناسب الهاتف؟ الفلاتر المتقدمة في sheet/panel لا تكدس controls بعرض صغير.

**المخالفة المؤكدة** هي فلتر ظاهر لا يغير نتيجة الاستعلام أو chip لا يمثل حالة فعالة. لا نثبت ذلك من أسماء المتغيرات وحدها؛ يحتاج تتبع Cubit/query واختبار.

### 13.2 تحديد السجلات

- أظهر checkbox الصف فقط إذا كان bulkSelection مفعلاً ويوجد إجراء جماعي حقيقي.
- وضّح selected count، وأبقِ التحديد متسقاً عند تغيير الصفحة/الفلتر. عند تغير مجموعة النتائج امسح التحديد أو اشرح أن التحديد محفوظ.
- «تحديد الصفحة» منفصل عن «تحديد كل النتائج المطابقة». الثاني يحتاج count من الخادم ونطاق query ثابتاً وتأكيداً.
- احمِ كل عملية على مستوى use case/API/RLS، وليس زر الواجهة فقط.
- أظهر نجاح/فشل جزئي مع عدد السجلات المتأثرة؛ لا تعرض نجاحاً عاماً إذا فشل جزء.

### 13.3 حجم الصفحة

المعيار المقترح 25 افتراضياً و10/25/50/100 كخيارات، لكن يجب أولاً فحص قيم `PagedQuery` و`CrudListConfig` الفعلية. لا يوجد دليل في config snippets التي تمت مراجعتها على قيمة page size موحدة لكل القوائم؛ لذلك تسجل حالياً «غير محسوم» حتى فحص محرك pagination والـCubits. لا تغيّرها قبل قياس زمن الاستعلام وحجم الصف.

## 14. سجل ملاحظات قابل للتحويل إلى خطة إصلاح

| ID | الملاحظة | الدليل | التقييم الحالي | الإجراء المطلوب | الأولوية |
|---|---|---|---|---|---|
| UX-001 | لا يوجد بعد تقرير مقارنة runtime لكل الـ37 قائمة على breakpoints | سجل الشاشة + configs | غير محسوم | screenshots/اختبارات 360,600,900,1200 وRTL/LTR والثيمين | P1 |
| UX-002 | بعض configs لا تصرح بـviewModes | ملفات configs المذكورة أعلاه | يحتاج حسم defaults | توثيق القرار صراحة في Brief/config | P2 |
| UX-003 | Banks يملك active filter builder لكن controls فارغة | banks_list_config.dart | ضعيف محتمل | فحص هل توجد فلاتر قابلة للإضافة؛ وإلا إزالة chips أو إضافة controls | P1 |
| UX-004 | Financial accounts لديها مجموعتا stats | financial_accounts_list_config.dart | ازدحام محتمل | فحص العرض ودمج/تبديل مجموعة حسب السياق | P1 |
| UX-005 | Cashboxes تعرض 3 StatItem | cashboxes_list_config.dart | موجود؛ responsiveness غير محسوم | اختبار 2-up ثم بطاقة ثالثة دون ضغط | P2 |
| UX-006 | Cost editor يستخدم AppFormDialog مباشرة | cost_editor_dialog.dart + editors.md | دين موثق | ترحيل إلى EntityEditor مع الحفاظ على draft والقواعد | P2 |
| UX-007 | لا توجد قاعدة موثقة لحجم الصفحة الموحد | configs + recipe | غير محسوم | تتبع PagedQuery/defaults ثم اعتماد options | P2 |
| UX-008 | بعض القوائم تعطّل bulkSelection | configs | قرار capability وليس عيباً | تحقق أن لا checkbox أو toolbar bulk يظهر | P2 |
| UX-009 | لا يوجد تدقيق شامل لحقول الشرح لكل محرر | editor file inventory | غير محسوم | جرد الحقول حسب الكيان وتصنيف helper text الضروري | P1 |
| UX-010 | لا يوجد تحقق بصري موثق لـProductLine في كل أماكن الاستعمال | CAT-10 spec | غير مثبت | مراجعة التنفيذ الحالي مقابل profile لكل سياق، وعدم افتراض الجرد منفذ | P1 |

## 15. معايير قبول الجرد قبل بدء خطة الإصلاح

يعتبر الجرد جاهزاً عندما:
- لكل شاشة route مسجل: config الفعلي، capabilities، filters، stats، views، row actions، bulk، editor launcher، parent scope، permissions.
- لكل محرر كيان: field inventory مع نوع الحقل، required، helper text، validation، conditional visibility، duplicate behavior.
- لكل قائمة: page size الافتراضي والخيارات، معنى تحديد الكل، sort contract، loading/empty/error/no-results states.
- لكل شاشة ذات اختلاف responsive: صور/اختبارات موثقة على عرض الهاتف واللوحي والحاسوب وRTL/LTR والثيمين.
- كل حكم «مخالف» مربوط بملف/سطر واختبار أو سلوك قابل لإعادة الإنتاج.
- كل «غير محسوم» له طريقة تحقق محددة ومالك/أولوية قبل تحويله إلى إصلاح.

**الخلاصة:** صار لدينا فحص فعلي لملفات إعدادات القوائم الأساسية وعينات محررات، مع مخالفات/مخاطر محددة. لكنه لا يدّعي إغلاق تدقيق كل حقل وكل breakpoint بعد؛ تبقى هذه بنود تحقق واضحة وليست عيوباً مفترضة.


---

## 16. تدقيق الكود الفعلي لمكوّن بطاقات الإحصاءات (السؤال الحاسم)

**النتيجة: نعم، يوجد مكوّن مشترك فعلي للبطاقة نفسها ولشريط الإحصاءات، لكن ليس كل شاشة تستخدمه.** تشابه المظهر وحده ليس أساس هذا الحكم؛ الحكم مبني على مسارات الاستيراد وتركيب Widgets.

### 16.1 طبقات المكوّن المشترك

| الطبقة | الملف | المسؤولية |
|---|---|---|
| البطاقة الواحدة | `lib/app/core/presentation/widgets/app_stat_card/app_stat_card.dart` — `AppStatCard` | عرض العنوان والقيمة والأيقونة والوصف، الحالة المختارة، loading skeleton، التفاعل الدلالي |
| شريط البطاقات | `lib/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart` — `ListStatsBar<F>` | توزيع البطاقات Responsive باستخدام LayoutBuilder + Wrap، وحساب العرض والأعمدة، وتمرير selected/onTap |
| تعريف عنصر الإحصاء | `lib/app/core/presentation/widgets/app_stats_bar/stat_item.dart` — `StatItem<F>` | بيانات العرض والـtone والفلتر الاختياري |
| تصميم البطاقة | `AppStatCard` يستعمل `AppCard` وAppBadge tone tokens وAppText وAppSkeleton | لا يعيد كل Feature رسم البطاقة |

بالتالي التوحيد ليس مجرد توحيد ألوان: الـWidget الفعلي للبطاقة الواحدة والـlayout العام مشتركين.

### 16.2 شاشات/Features ثبت أنها تستخدم الشريط المشترك

كل الملفات التالية تستورد `ListStatsBar` و`StatItem` وتعيد بناء بيانات الإحصاء الخاصة بمجالها فقط:

- Catalog: Brands (`BrandStatsBar`)، Colors (`ColorStatsSection`)، Attributes (`AttributeStatsSection`)، Categories (`CategoryStatsBar`)، Genders (`GenderStatsBar`)، Product Types (`ProductTypeStatsBar`)، Option Sets (`OptionSetStatsSection`)، Sports (`SportStatsSection`)، Tags (`TagStatsSection`)، Units (`UnitStatsSection`)، Size Systems (`SizeSystemStatsBar`).
- Finance: Banks (`BankStatsBar`)، Cashboxes (مباشرة داخل `cashboxes_list_config.dart`)، Financial Accounts (مباشرة داخل `financial_accounts_list_config.dart`)، Finance Master (`FinanceMasterStatsBar`).
- Organization: Warehouses (مباشرة داخل `warehouses_list_config.dart`).
- Parties: `PartyStatsBar`.

في هذه الحالات، اختلاف الـlabels والقيم والأيقونات وعدد البطاقات والفلتر هو اختلاف بيانات/سلوك المجال، وليس تنفيذاً محلياً لشكل البطاقة.

### 16.3 استثناء مثبت: إحصاءات المنتجات

الملف:
`lib/app/features/catalog/products/presentation/widgets/product_catalog_stats.dart`

هذا المكوّن **لا يستخدم** `AppStatCard` ولا `ListStatsBar` ولا `StatItem`. يبني الإحصاءات محلياً عبر:
- `Wrap` و`SizedBox`
- `AppCard` مباشرة
- `Column` و`AppText`

ويعرض total/draft/published/archived. لذلك هو تنفيذ محلي لبطاقة الإحصاء، حتى لو استعمل AppCard العام كغلاف. هذا استثناء حقيقي يحتاج قراراً: إما تحويله إلى `ListStatsBar<...>` مع StatItem إن كان سلوكه مناسباً، أو تعريف سبب موثق لإبقائه مختلفاً (مثلاً اختلاف دلالات شاشة المنتجات/تفاعلها). لا أعتبره موحداً حالياً.

### 16.4 استثناء/تركيب خاص وليس بطاقة محلية

`FinanceMasterStatsBar` يبني أكثر من `ListStatsBar` داخل `Column` (مجموعة الحالة، ثم applies-to، ثم payment type بحسب نوع القائمة). كل بطاقة ما زالت `AppStatCard` عبر الشريط المشترك؛ الاختلاف في تجميع مجموعات الفلاتر وعدد الصفوف، لا في مكوّن البطاقة. يستحق مراجعة هل كل المجموعات لازمة في أعلى الصفحة، لكنه ليس duplicate card implementation.

`FinancialAccountsListConfig` كذلك يركب مجموعتي `ListStatsBar` منفصلتين؛ البطاقات نفسها مشتركة.

### 16.5 الاختبارات التي تثبت السلوك المشترك

- `test/core/presentation/widgets/app_stat_card_test.dart`: اختبار البطاقة، loading، null value، selected، التفاعل، والبطاقة المعلوماتية غير القابلة للنقر.
- `test/core/presentation/widgets/list_stats_bar_test.dart`: يختبر عدد البطاقات وتساوي عروضها عند widths 360/600/1200، وكذلك loading مع بقاء عدد البطاقات.
- هذا يثبت سلوك Core على مستوى Widget tests، لكنه لا يثبت أن كل صفحة موصولة به أو أن كل Feature stats data صحيحة.

### 16.6 ملاحظات كودية محددة

1. `ListStatsBar.build` يحسب `columns = max(2, min(items.length, fit))`. إذا استُخدم مع عنصر إحصاء واحد، سيحسب عرضاً كعمودين ويترك نصف المساحة غير مستغلة. لم يثبت من الملفات التي راجعناها وجود استدعاء بقائمة من عنصر واحد؛ لكنها edge case في الـCore تستحق test/قرار (إما عمود واحد عند items.length == 1 أو منع قائمة أحادية).
2. `AppStatCard` يملك `compact`، والشريط يمرر `compact: true` دائماً؛ بذلك تحافظ قوائم CRUD على variant واحد. الاستعمال المباشر لـAppStatCard خارج ListStatsBar يحتاج مراجعة منفصلة إن وجد.
3. بعض Feature wrappers تعيد بناء StatItem lists محلياً. هذا متوقع ومطلوب لأن Core لا ينبغي أن يعرف أسماء كيانات المجال أو filters الخاصة بها. لا توحّد هذه الملفات في Core؛ وحّد فقط أي رسم بصري مكرر أو layout behavior.
4. لا يوجد دليل في هذا الفحص على أن كل شاشات CRUD الـ37 لديها Stats أصلاً. الشاشات التي لا تملك مؤشراً ذا معنى يجب أن تبقى بلا إحصاءات بدلاً من إضافة بطاقات فارغة.

### 16.7 الحكم النهائي المطلوب

| السؤال | الجواب |
|---|---|
| هل البطاقة نفسها مشتركة؟ | نعم: `AppStatCard` في Core |
| هل ترتيب/توزيع البطاقات مشترك؟ | نعم: `ListStatsBar` |
| هل تعريف قيم كل مجال مشترك؟ | لا، وهو صحيح أن يبقى Feature-owned عبر `StatItem` |
| هل كل شاشات CRUD تستخدمه؟ | لا؛ Products استثناء واضح، وبعض الشاشات لا تملك Stats |
| هل يوجد تكرار كامل لبطاقة الإحصاء في الكود؟ | نعم، على الأقل `ProductCatalogStats` يبنيها محلياً بـAppCard |
| هل المهمة مكتملة بالكامل؟ | تدقيق Core وملفات الاستعمال أعلاه مكتمل لهذه الجزئية؛ لا أزعم مسحاً شاملاً لكل استعمال AppCard في التطبيق كله أو تشغيل الاختبارات محلياً |

**الإجراء المقترح لخطة الإصلاح:** اجعل `ListStatsBar + StatItem + AppStatCard` المسار الافتراضي لإحصاءات قوائم CRUD. راجع `ProductCatalogStats` أولاً لتقرر إن كان يجب نقله إلى المسار المشترك. أضف اختبار حالة عنصر واحد إلى `list_stats_bar_test.dart`. لا تنقل حسابات الإحصاءات أو Cubits أو Domain filters إلى Core.


## 17. توسيع تدقيق الإحصاءات: عدد البطاقات والاختلافات

### 17.1 معيار العد
يُحسب عدد البطاقات من عناصر StatItem داخل كل ListStatsBar على حدة. إذا احتوت الشاشة على أكثر من ListStatsBar، تسجل المجموعات منفصلة؛ ولا تجمع أعدادها إلا إذا كانت تظهر معاً فعلياً.

### 17.2 أعلى الأعداد المثبتة في الملفات المفحوصة
| الملف/الشاشة | العدد | التنفيذ | الحكم |
|---|---:|---|---|
| CategoryStatsBar — catalog/categories/presentation/widgets/category_stats_bar.dart | 6 | ListStatsBar + ستة StatItem | مشترك؛ أعلى عدد مؤكد في هذه الجولة |
| BrandStatsBar — catalog/brands/presentation/widgets/brand_stats_bar.dart | 5 | ListStatsBar + خمسة StatItem | مشترك |
| ColorStatsSection — catalog/colors/presentation/sections/color_stats_section.dart | 5 | ListStatsBar + خمسة StatItem | مشترك |
| FinancialAccountsListConfig | مجموعتان: 3 + 2 | ListStatsBar منفصلتان | البطاقات مشتركة؛ التجميع خاص بالشاشة |
| ProductCatalogStats | 4 | Wrap + AppCard محلي | استثناء محلي مثبت |

**شرط أكثر من 7:** لم أعثر على شاشة مثبتة بأكثر من 7 بطاقات في مجموعة واحدة ضمن الملفات التي فُحصت. أعلى حالة مؤكدة هي Categories بعدد 6. لا أنسب هذا العدد إلى كامل المشروع قبل إكمال المسح الشامل.

### 17.3 عينات إضافية مفحوصة
Attributes: 4؛ Genders: 3؛ Option Sets: 3؛ Product Types: 4؛ Size Systems: 3؛ Sports: 3؛ Tags: 3؛ Units: 3؛ Banks: 3؛ Parties: 3؛ Warehouses: 1؛ Cashboxes: 3. جميع هذه العينات تستخدم ListStatsBar وStatItem، باستثناء ProductCatalogStats المذكور أعلاه.

### 17.4 اختلافات بنيوية وملاحظات
1. اختلاف عدد العناصر والـlabels والـfilters داخل Feature wrappers اختلاف بيانات مجال، وليس تكراراً لرسم البطاقة.
2. FinanceMasterStatsBar وFinancialAccountsListConfig يركبان مجموعات ListStatsBar متعددة. يلزم فحص ظهورها وترتيبها على الهاتف، لكن البطاقة نفسها مشتركة.
3. ProductCatalogStats هو الاستثناء المحلي المؤكد: يستخدم Wrap وAppCard بدلاً من StatItem وListStatsBar وAppStatCard.
4. ListStatsBar يحسب الأعمدة بحد أدنى اثنين. ملف Warehouses المفحوص يمرر عنصراً واحداً؛ لذلك يلزم اختبار حالة العنصر الواحد وتحديد ما إذا كان ينبغي عرض عمود واحد أو الإبقاء على السلوك الحالي.

### 17.5 حدود هذه الجولة
تم فحص ملفات wrappers ذات أسماء الإحصاءات وعدد من configs مباشرة، وليس كل ملفات Dart الـ2,974 بحثاً عن تنفيذ محلي قد لا يحمل اسماً يتضمن stats. لم تُشغّل Flutter tests ولم تُجرَ اختبارات runtime أو screenshots. الاستثناء المحلي للمنتجات والتوحيد في wrappers المذكورة مثبتان؛ أما عدم وجود شاشة بأكثر من 7 في كامل المشروع فلم يثبت بعد. الجولة التالية المطلوبة: مسح كل ملفات presentation بحثاً عن AppCard وCard وWrap وGridView مع تتبع النتائج حتى Widget الفعلي.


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
