# S6 · طلباتي — Screen Design Brief

P5 · `portalOrders` — `/sales-portal/orders` · فهرس قراءة لمستندات الموظف · `pages/my_orders_page.dart`.

[تقرير P0 والعقد والضوابط المشتركة](sales-portal-P0-ui-report.md) · المراجع هو مالك المشروع · بانتظار الاعتماد، دون استثناء معتمد.

يدخل الموظف من S1 أو من رقم الإرسال في S4 لمعرفة مصير طلبه اليوم. نطاق `sales_portal.order` للمستخدم الحالي وفرعه فقط. لا توسيع إلى طلبات الآخرين بدور المدير. تفتح البطاقة [S4](sales-portal-S4.md) في وضع يحدده الرد الحديث، وتنفَّذ عمليات الطلب في سياقه.

## مخطط القراءة

| الجهاز | ترتيب العناصر والسلوك |
|---|---|
| الموبايل | مسار وعنوان اليوم ثم ملخص ملتف وأدوات. بطاقات تعرض الرقم والحالة أولاً ثم السبب والزبون والقطع والوقت. فتح الطلب باللمس. |
| التابلت | شريط ملخص ثم أدوات تلتف. بطاقات في العمودي وجدول عند الاتساع. يظهر سبب الإرجاع نصاً داخل السجل. |
| اللابتوب | مسار ثم ملخص وأدوات وجدول كامل مع ترقيم. فتح بالصف أو Enter. يعود التركيز للرقم بعد إغلاق تفاصيله. |

`CrudListScreen` مع `CrudListConfig` و`CrudDataSection` للمقارنة، دون محرر صف. `portal_my_carts(p_branch,p_query)` لليوم المحلي `day`، و`status[]` و`limit,offset`. `items,total,has_more`. هوية الصف `uuid`، و`order_no` عند الإرسال فقط. اعرض `customer_name,line_count,piece_count,return_reason,sent_at,updated_at,status`. لا تنسب وقت إرسال إلى مسودة. يحتاج `approx_total` إلى عملته قبل العرض.

- ملخص «الكل» و«المُعاد» من `total` لنطاق اليوم نفسه دون قيد الحالة ثم مع `RETURNED`. يفعّل النقر شرط الحالة ويعيد الإجمالي مسحه. لا سبع بطاقات. البحث برقم الطلب والفرز بالوقت أو الرقم مع `uuid` لكسر التعادل مطلوبان من الباك قبل P5. لا بحث داخل الصفحة وحدها.
- افتح الطلب بـ`uuid` و`include_items=true`. `OPEN` لاستكمال التجهيز، `RETURNED` يعرض السبب قبل التعديل وإعادة الإرسال، `SENT` بانتظار الكاشير، `CLAIMED` عند كاشير واحد، `CONVERTED` تم البيع، `CANCELLED` ملغى، `EXPIRED` منتهٍ. يعيد الخادم تقييم الانتهاء عند القراءة، فلا تبدّل الحالة بساعة الجهاز.
- إلغاء الطلب المفتوح من سياقه بعد التأكيد في `OPEN/SENT/RETURNED` فقط. `portal_cancel_cart(p_uuid,p_reason?)` لصاحبه أو مخوّل `sales_portal.settings` وفق نطاق العقد. لا تخوّل صلاحية الإلغاء قراءة فهرس آخر. عند `CART_CLAIMED,CART_LOCKED,CART_NOT_CANCELLABLE` أو انقطاع الرد أعد تحميل الطلب قبل أي محاولة جديدة.
- بعد الإلغاء أو تعديل المُعاد حدّث القائمة والملخص معاً. ميّز «لا طلبات اليوم» مع العودة إلى S1 من «لا طلبات توافق التصفية» مع المسح. لا طباعة أو نسخ لمستندات البيع.

**اختبار القبول** طلب يوم سابق أو لمستخدم آخر، رقم لم يسند بعد، انتقال عند منتصف اليوم المحلي، سباق إلغاء واستلام، سبب إرجاع طويل، وطلب أصبح محوّلاً بين فتح القائمة والتفاصيل.

**مرجع Core** · [crud_list_config.dart](../../lib/app/core/presentation/widgets/crud_list/crud_list_config.dart) · [crud_list_config_test.dart](../../test/core/presentation/widgets/crud_list/crud_list_config_test.dart) يحدد سلوكاً مرجعياً، ويظل اختبار الشاشة نفسها مؤجلاً للتنفيذ.

## قرارات القدرات

| Capability | Yes/No | Reason (one line) |
|---|---|---|
| Header count | Yes | CrudCapabilities.showCount مع total لكامل النتائج. |
| Statistics/KPIs | Yes | statsBuilder وListStatsBar.standard لعدّادات الخادم المحددة أعلاه. |
| Search | Yes | showSearch للرقم بعد دعم الخادم، معلّق حالياً. |
| Filters / clear chips | Yes | ListStatsBar.standard لفلتر المُعاد والكل، وactiveFilters للمسح. |
| Sort | Yes | CrudSortConfig للرقم والوقت بعد إضافة الفرز الخادمي. |
| Paging / page-size | Yes | PagedQuery وonPageSizeChanged ضمن سقف الخادم. |
| Table | Yes | CrudDataSection.columns للمقارنة، DataTableColumn.numeric للأعداد. |
| Cards | Yes | cardBuilder يحفظ الهوية والإجراء في العرض الضيق. |
| Grid | No | لا مجموعة صور لنتائج متعددة. |
| View switching | No | مهمة واحدة، لا مجموعات بيانات بديلة. |
| Central field visibility | No | لا سياسة مستقلة لتخصيص الحقول. |
| Mode persistence | Yes | ViewModeCubit مع screenId مستقل للجدول والبطاقات عند اتساعهما. |
| Selection | No | فتح عنصر واحد فقط، bulkSelection معطّل. |
| Bulk actions | No | كل طلب له حالة مستقلة. |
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
| Currency/units | Yes | AppBatchedMoneyText للإجمالي بعد ورود currency_id، والقطع من piece_count. |
| Open detail | Yes | onRowTap يعيد جلب S4 بالهوية لا برقم اليوم. |
| Detail identity / status | Yes | AppBadge للحالة مع رقم الطلب أو وصف قيد التجهيز. |
| Detail sections / tabs | No | لا أقسام تفاصيل كيان مستقل. |
| Related records / usage | Yes | قراءة cart الكاملة عند فتح السجل فقط. |
| Breadcrumb / back | Yes | AppBreadcrumb وGoRouter للعودة إلى الأب المصرّح. |
| Confirmation + dirty | Yes | showConfirmDialog قبل الإلغاء في سياق المستند. |
| Entity selection | No | لا مرجع كيان للاختيار أو مصدر جديد للنشر. |
| Responsive phone/tablet/desktop | Yes | ScreenEngine وقيود اللوحة وفق المخطط أعلاه لمنع قصّ الإجراء. |
| RTL/LTR, language | Yes | AppKey بالعربية والإنكليزية ومحاذاة اتجاهية وعزل الأرقام. |
| Theme/density/accessibility | Yes | context.ui والثيمان مع تكبير النص وتركيز ظاهر وتسميات للمس. |
| Report period/totals/drill-down | No | لا تحليل دوري أو حفر في تقرير. |
| Wizard progress/resume | No | لا خطوات معالج متتابعة. |
