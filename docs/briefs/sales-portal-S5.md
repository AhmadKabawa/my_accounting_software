# S5 · اختيار الزبون — Screen Design Brief

P5 · نافذة اختيار على `portalCart` — `/sales-portal/cart` أو سلة محفوظة · `dialogs/customer_picker.dart`.

[تقرير P0 والعقد والضوابط المشتركة](sales-portal-P0-ui-report.md) · المراجع هو مالك المشروع · بانتظار الاعتماد، دون استثناء معتمد.

من [S4](sales-portal-S4.md) يربط صاحب سلة قابلة للتحرير زبوناً واحداً أو يختار «بلا زبون». لا رابط ولا بند قائمة مستقل. `sales_portal.order` في الفرع وحق تعديل السلة شرطان. الإضافة السريعة عملية مستقلة عن البحث ولا تمنح وصولاً إلى سجل الأطراف.

## التخطيط والتفاعل

| الجهاز | ترتيب العناصر والسلوك |
|---|---|
| الموبايل | ورقة بعرض المساحة الآمنة، بحث ثم نتائج باسم وهاتف في سطرين، مسح الاختيار وإضافة مأذونة فوق لوحة المفاتيح. |
| التابلت | نافذة مقيدة بعرض الحاوية، الاختيار الحالي ثم البحث وقائمة متمررة وإجراءات مستقرة. |
| اللابتوب | منتقٍ عند حقل الزبون، تركيز البحث ثم الأسهم وEnter للاختيار وEscape للعودة. الهاتف معزول اتجاهياً. |

`CoreEntityPickerField<int>.fromSource` في السلة يستعمل `EntityPickerSource` من البوابة مع `canRead` و`single` ومسح متاح. لا نافذة ثانية لتقليد منتقي Core. يرجع التركيز إلى الحقل عند الإغلاق. الاسم الطويل يلتف والهاتف يميّز المتشابهين.

- لا اختيار تلقائي ولو ظهرت نتيجة واحدة. استعد `customer.customer_id,name,phone` للسلة المحفوظة فقط. `AppEntityOption` يربط المعرّف بالاسم والهاتف كسطر ثانٍ. ميّز المرجع غير المتاح دون إسقاطه بصمت، وامنع إعادة اختياره حتى التصحيح.
- بعد حرفين من الاسم أو الهاتف أرسل `portal_customer_search(p_branch,p_query,p_offset)` مع تجاهل الرد القديم. `items[{customer_id,name,phone}],has_more` حتى 20 في الدفعة. فعّالون فقط، بلا رصيد أو ائتمان. `QUERY_TOO_SHORT` يعيد الإرشاد. افصل «لا مطابق» عن الخطأ وإعادة المحاولة.
- `AppEntityQuickAdd` عند `canQuickAdd` و`parties.quick_add`. استخدم مدخل `PartiesRoutes.quickCreateCustomer` المشترك كما في `pos_quick_customer.dart` عبر عقد المسار فقط. الاسم والهاتف مطلوبان وفق المحرر، وتُراجع الصلاحية بعد الرجوع. لا تستورد تنفيذ POS.
- يستدعي مستودع البوابة `quick_add_customer` بالاسم والهاتف عبر عقد الباك. أدخل الخيار وحدده بعد نجاح مؤكد. عند `existing=true` استعمل `customer_id` القائم. عند غموض الرد أعد البحث بالهاتف قبل إعادة المحاولة. إلغاء المحرر أو المنتقي يترك السلة كما كانت. «بلا زبون» يمسح المرجع صراحةً ويحفظه S4.
- المستهلك الحالي S4 فقط، فلا تسجيل عام لمصدر البحث المقيد. لا تُستخدم `pos_customer_search` أو صلاحية إدارة الأطراف بديلاً عن بحث البوابة.

**اختبار القبول** استعادة اختيار خارج الصفحة، وصول بحث أقدم بعد الأحدث، هاتف مكرر، نتيجة فارغة، رفض الإضافة مع استمرار البحث، فقد الصلاحية أثناء المحرر، إلغاء ومسح صريح.

**مرجع Core** · [core_entity_picker_field.dart](../../lib/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart) · [entity_picker_source_test.dart](../../test/core/presentation/widgets/entity_picker_source_test.dart) يحدد سلوكاً مرجعياً، ويظل اختبار الشاشة نفسها مؤجلاً للتنفيذ.

## قرارات القدرات

| Capability | Yes/No | Reason (one line) |
|---|---|---|
| Header count | No | لا مجموعة مرقمة في هذا السياق. |
| Statistics/KPIs | No | المهمة فردية بلا مؤشرات تجميعية. |
| Search | Yes | onSearchChanged في المصدر يطلب الاسم أو الهاتف بعد حرفين. |
| Filters / clear chips | No | لا استعلام متعدد الشروط. |
| Sort | No | ترتيب المصدر البعيد، لا فرز محلي لصفحة جزئية. |
| Paging / page-size | Yes | hasMore وonLoadMore بالـoffset، حجم ثابت للمنتقي. |
| Table | No | لا مقارنة بين سجلات. |
| Cards | No | لا سجلات تستدعي cardBuilder. |
| Grid | No | لا مجموعة صور لنتائج متعددة. |
| View switching | No | مهمة واحدة، لا مجموعات بيانات بديلة. |
| Central field visibility | No | لا سياسة مستقلة لتخصيص الحقول. |
| Mode persistence | No | لا تبديل بين أنماط محفوظة. |
| Selection | No | لا عملية على مجموعة صفوف. |
| Bulk actions | No | لكل عملية نطاق فردي. |
| Add / quick create | Yes | canQuickAdd وAppEntityQuickAdd مع صلاحية مستقلة. |
| Edit | No | لا محرر سجلات في هذا المسار. |
| Duplicate | No | نسخ الهوية أو السياق غير مطلوب. |
| Delete | No | لا عقد لحذف سجل. |
| Archive / activate / deactivate | No | لا دورة تفعيل لكيان هنا. |
| Per-row actions | No | لا أفعال صف مستقلة. |
| Export | No | لا عقد استخراج مأذون. |
| Printing | No | المخرجات على الشاشة فقط في V1. |
| Empty without filters | No | قبل البحث يُعرض إرشاد الحرفين دون ادعاء خلو السجل. |
| No results | Yes | المنتقي يعرض نتيجة خالية ويسمح بتغيير البحث. |
| Loading | Yes | EntityPickerSource.isLoading للبحث والصفحة التالية. |
| Error / retry / stale | Yes | loadError وonRetry يحفظان الاختيار المصرح. |
| Refresh | Yes | تحديث خيارات المصدر بعد نجاح الإنشاء. |
| Branch/role access | Yes | AccessSnapshot للفرع ثم تحقق الخادم لكل فعل. |
| Currency/units | No | لا مبالغ أو وحدات معروضة. |
| Open detail | No | لا وجهة تفصيل إضافية. |
| Detail identity / status | No | لا سجل مستقل له حالة. |
| Detail sections / tabs | No | لا أقسام تفاصيل كيان مستقل. |
| Related records / usage | No | لا علاقات إضافية مأذونة. |
| Breadcrumb / back | Yes | إغلاق المنتقي يعيد التركيز لحقل S4. |
| Confirmation + dirty | Yes | حراسة المحرر المشترك أثناء الإدخال والحفظ، والإلغاء لا يبدّل الاختيار. |
| Entity selection | Yes | CoreEntityPickerField.fromSource لمرجع customer_id اختياري واحد. |
| Responsive phone/tablet/desktop | Yes | ScreenEngine وقيود اللوحة وفق المخطط أعلاه لمنع قصّ الإجراء. |
| RTL/LTR, language | Yes | AppKey بالعربية والإنكليزية ومحاذاة اتجاهية وعزل الأرقام. |
| Theme/density/accessibility | Yes | context.ui والثيمان مع تكبير النص وتركيز ظاهر وتسميات للمس. |
| Report period/totals/drill-down | No | لا تحليل دوري أو حفر في تقرير. |
| Wizard progress/resume | No | لا خطوات معالج متتابعة. |
