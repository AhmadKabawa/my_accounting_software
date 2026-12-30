# S1 · كتالوج البيع — Screen Design Brief

P3 · `portalCatalog` — `/sales-portal` · فهرس قراءة بصري · `pages/catalog_page.dart`.

[تقرير P0 والعقد والضوابط المشتركة](sales-portal-P0-ui-report.md) · المراجع هو مالك المشروع · بانتظار الاعتماد، دون استثناء معتمد.

بعد اختيار الفرع يهبط صاحب البوابة وحدها هنا. هدف الموظف إيجاد منتج منشور ثم فتح [S2](sales-portal-S2.md) أو [المسح](sales-portal-S3.md) دون اشتراط وردية. يلزم `sales_portal.access`. تظهر السلة وطلباتي مع `sales_portal.order` عند توافر P5، ووضع العميل والإعدادات مع P7.

## المخطط الأولي بترتيب القراءة

| المنطقة | الموبايل | التابلت | اللابتوب |
|---|---|---|---|
| رأس الفرع والملخص | العنوان ثم عدّادان | العدّادان متجاوران | العنوان وإجراءات البوابة ثم العدّادان |
| أدوات البحث | بحث ومسح ثم تصنيفات وزر الفلاتر والفرز | بحث ومسح وتصنيفات وشريط اختيارات | بحث ومسح وتصنيفات وفرز فوق الشبكة |
| بداية المحتوى | ورقة فلاتر سفلية عند الطلب | لوحة فلاتر جانبية تُغلق لاستعادة العرض | عمود فلاتر ثابت |
| النتائج والصفحات | عمودان | 3–4 أعمدة | 4–6 أعمدة |
| نهاية المحتوى | زر سلة عائم بعدّاد يفتح صفحة كاملة | السلة لوحة جانبية، تتناوب مع الفلاتر عند الضيق | السلة لوحة جانبية مستقلة |

يمتلك `CrudListScreen` التمرير والصفحات، ويضبط `CrudListConfig` الأدوات و`CrudDataSection.gridBuilder` البطاقة. احجز نهاية للزر كي لا يغطي آخر بطاقة. قياس الأعمدة بعد الألواح. يحسب `AppDataGrid` الأعمدة من `gridTileWidth` دون معامل عدد مباشر. تُختبر الملاءمة مع الفلاتر الثابتة قبل P3، وأي نقص يُعالج في Core وفق إجراء التغيير.

## عقد القراءة والاختيار

- `portal_catalog_products(p_branch,p_query,p_audience)` مع `staff`. المفتاح `product_id`. ترتيب البطاقة صورة `image_url` أو بديل مسمّى، `name` ثم `brand.name` ثم `price.min/max` مع `currency_id` كسعر واحد أو مدى، ثم `colors` بالاسم والعينة و`stock` وفق النمط. يلتف الاسم الطويل قبل السعر. لا تُستنتج إتاحة كل لون من مخزون المنتج.
- يُمرر `matched_variant_id` أو `single_variant_id` كمرشح للتفاصيل يعاد التحقق منه، ولا تعني `variant_count` كمية متاحة. لا إضافة تلقائية.
- سعر الموظف من قائمة الفرع الافتراضية الفعّالة غير المدموجة كما يعيدها الخادم. لا يعتمد عرض المنتج على `user_price_lists` أو `erp.allowed_price_list_ids` ولا يختار الموظف قائمة POS. يثبّت P2 مصدر القائمة.
- `q` للاسم أو SKU أو الباركود. الترتيب المقترح `name` ثم تتاح `price_asc` و`price_desc` و`newest`. يلزم تثبيت كاسر التعادل `product_id`. الاستجابة `items,total,has_more`. يعيد تغيير البحث أو الفرز `offset` للصفر.
- `portal_catalog_facets(p_branch,p_query)` يعيد `categories` مع `parent_id`، و`brands, colors, sizes, genders, age_groups, sports, seasons`. خيارات `id,name,count` مرتبطة ببقية الفلاتر. تقابلها `category_ids, brand_ids, color_ids, size_ids, gender_ids, age_group_ids, sport_ids, season_ids` بالترتيب.
- اختيار متعدد خالٍ مبدئياً، عبر `CoreEntityPickerField.fromSource` فوق `AppEntityPicker`. ربط التصنيف العلوي بنفس الاختيار. استعادة الاسم بالمعرّف من المصدر، وسم المفقود وإتاحة مسحه. لا إنشاء من فلتر. فشل الخيارات يُعاد وحده. مدى `price_min/price_max` ضمن عملة `price`، يتحقق من ترتيب الحدين، و`only_available` غير مفعّل ابتداءً مع احترام `show_unavailable`.
- الملخص للموظف يعرض إجمالي المطابق والمتوفر من `total` لاستعلامين متطابقين عدا شرط التوفر، دون عدّ عناصر الصفحة. لا تعرض مؤشراً يكشف توفرًا محجوباً، راجع طلب التقرير. لا تبويب بيانات أو مصدر منتجات عام جديد.

**اختبار القبول** اكتب بحثاً ثم غيّر الفرع قبل وصوله، امسح التصنيف وأعد الفرز، افتح بطاقة بلا صورة ثم ارجع إلى الموضع نفسه. ميّز «لا منتجات منشورة» من «لا نتائج» مع مسح الشروط، وفشل الشبكة من منع الوصول.

**مرجع Core** · [crud_data_section.dart](../../lib/app/core/presentation/widgets/crud_list/crud_data_section.dart) · [crud_data_section_test.dart](../../test/core/presentation/widgets/crud_list/crud_data_section_test.dart) يحدد سلوكاً مرجعياً، ويظل اختبار الشاشة نفسها مؤجلاً للتنفيذ.

## قرارات القدرات

| Capability | Yes/No | Reason (one line) |
|---|---|---|
| Header count | Yes | CrudCapabilities.showCount مع total لكامل النتائج. |
| Statistics/KPIs | Yes | statsBuilder وListStatsBar.standard لعدّادات الخادم المحددة أعلاه. |
| Search | Yes | showSearch وPagedListCubit.searchChanged للبحث الخادمي. |
| Filters / clear chips | Yes | filterControls وactiveFilters لشروط الكتالوج ومسح كل اختيار. |
| Sort | Yes | CrudSortConfig بمفتاحين على الأقل وترتيب ثابت قبل الصفحة. |
| Paging / page-size | Yes | PagedQuery وonPageSizeChanged ضمن سقف الخادم. |
| Table | No | الصورة والألوان أهم من المقارنة الجدولية. |
| Cards | No | البطاقة ضمن gridBuilder فقط دون وضع بطاقات مستقل. |
| Grid | Yes | viewModes مع gridBuilder لاختيار المنتج بصرياً. |
| View switching | No | مهمة واحدة، لا مجموعات بيانات بديلة. |
| Central field visibility | Yes | stock وprice من إسقاط الخادم نفسه في الشبكة والتفاصيل. |
| Mode persistence | No | شبكة واحدة دون وضع بديل. |
| Selection | No | فتح عنصر واحد فقط، bulkSelection معطّل. |
| Bulk actions | No | لا إجراء جماعياً على المنتجات. |
| Add / quick create | No | showAddAction معطّل في فهرس القراءة. |
| Edit | No | الصف يفتح سياقه فقط، لا flows للتعديل. |
| Duplicate | No | duplicate معطّل لحماية الهوية. |
| Delete | No | لا عقد لحذف سجل. |
| Archive / activate / deactivate | No | لا دورة تفعيل لكيان هنا. |
| Per-row actions | No | showRowActions معطّل، الفتح عبر onRowTap. |
| Export | No | لا عقد استخراج مأذون. |
| Printing | No | المخرجات على الشاشة فقط في V1. |
| Empty without filters | Yes | CrudEmptyState يوضح غياب السجلات في النطاق. |
| No results | Yes | مفاتيح noResults وclearFilters لاستعادة النتائج. |
| Loading | Yes | CrudListStateView يحفظ ترتيب الملخص والأدوات أثناء التحميل. |
| Error / retry / stale | Yes | CrudListStateView وrefreshFailure مع تنبيه وإعادة محاولة. |
| Refresh | Yes | showRefresh وPagedListCubit.refresh لاستعادة الحالة الحديثة. |
| Branch/role access | Yes | AccessSnapshot للفرع ثم تحقق الخادم لكل فعل. |
| Currency/units | Yes | AppMoneyDisplayBatch وAppBatchedMoneyText لطرفي المدى مع العملة. |
| Open detail | Yes | onRowTap يفتح S2 بالمعرّف ويحفظ الاستعلام. |
| Detail identity / status | No | لا سجل مستقل له حالة. |
| Detail sections / tabs | No | لا أقسام تفاصيل كيان مستقل. |
| Related records / usage | No | لا علاقات إضافية مأذونة. |
| Breadcrumb / back | No | جذر واضح للبوابة بعد اختيار الفرع. |
| Confirmation + dirty | No | القراءة وحدها لا تنتج تعديلات معلقة. |
| Entity selection | Yes | EntityPickerSource لخيارات facets داخل البوابة فقط. |
| Responsive phone/tablet/desktop | Yes | ScreenEngine وقيود اللوحة وفق المخطط أعلاه لمنع قصّ الإجراء. |
| RTL/LTR, language | Yes | AppKey بالعربية والإنكليزية ومحاذاة اتجاهية وعزل الأرقام. |
| Theme/density/accessibility | Yes | context.ui والثيمان مع تكبير النص وتركيز ظاهر وتسميات للمس. |
| Report period/totals/drill-down | No | لا تحليل دوري أو حفر في تقرير. |
| Wizard progress/resume | No | لا خطوات معالج متتابعة. |
