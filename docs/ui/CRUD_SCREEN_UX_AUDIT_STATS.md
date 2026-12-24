# تدقيق بطاقات الإحصاءات

[الجرد الرئيسي والسياق](CRUD_SCREEN_UX_AUDIT.md)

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
