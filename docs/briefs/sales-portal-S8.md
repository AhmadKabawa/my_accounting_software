# S8 · طلبات الصالة داخل الكاشير — Screen Design Brief

P6 · `PosRoutes.sale` — `/pos/sale` · فهرس قراءة داخل مستند POS مع حوار إرجاع · `lib/app/features/pos/presentation/pos_floor_orders.dart` مقترح.

[تقرير P0 والعقد والضوابط المشتركة](sales-portal-P0-ui-report.md) · المراجع هو مالك المشروع · بانتظار الاعتماد، دون استثناء معتمد.

من رأس `PosSale` في `PosWorkspacePage` يفتح الكاشير طلباً لملء تبويب جديد دون إعادة إدخال أو مساس بسلة أخرى. لا مسار من البوابة. يشترط دخول POS المأذون و`pos.session` و`sales.create` ووردية مفتوحة للمستدعي في فرع نقطة البيع. يُراجع الخادم الوردية في كل عملية. تعتمد الشاشة على مستودع `pos` القائم ونماذج الاستلام من P4 داخل الميزة نفسها.

## المخطط

| الجهاز | الصندوق والمراجعة | بعد الاستلام |
|---|---|---|
| الموبايل | زر بعدّاد في رأس البيع، عرض كامل ببطاقات تبدأ بالرقم والوقت والتنبيهات. فتح البطاقة يعرض سياق الاستلام. | الرجوع لتبويب السلة والتنبيهات بجوار البنود، والإرجاع في ورقة آمنة. |
| التابلت | لوحة جانبية تنطوي، بطاقات أو جدول عند الاتساع، تفاصيل الطلب في الحيز نفسه عند الضيق. | التبويب الجديد في مساحة البيع وحوار إرجاع مقيّد. |
| اللابتوب | لوحة عريضة بجدول، التركيز على البحث عند دعمه، Enter للمراجعة ثم استلام صريح. | يعرض `PosLayout` السلة والتسوية المعتادة، والإرجاع في حوار مركزي. |

## دورة الكاشير ومسودة الاستلام

1. `portal_cart_inbox(p_branch,p_session,p_query)` مع `limit,offset` يعرض `SENT` في الفرع و`CLAIMED` للمستدعي فقط. مفتاح الصف `uuid`. اعرض `order_no,created_by_name,customer_name,piece_count,line_count,sent_at,expires_at,status,claimed_by_me` ووسمين نصيين لـ`price_changed,availability_warning`. مؤشر السعر الأولي مقابل قائمة الفرع الافتراضية بعملة الطلب، وقد يتغير عند الاستلام بقائمة التبويب.
2. زر «طلبات الصالة» يعرض `sent_count` فقط. تحديث كل 20 ثانية مع زر يدوي دون تداخل، يتوقف بانتهاء الوردية أو مغادرة مساحة البيع. فشل التحديث يُعلّم العدّاد قديماً دون تصفير. أعد التحقق قبل الإجراء. الملخص يعرض الإجمالي والمنتظر في النطاق نفسه بعد تثبيت العدّادات والبحث والفرز.
3. `CrudListScreen` و`CrudListConfig` و`CrudDataSection` تفتح سياق `AppDetailsPanel` من بيانات الصف. لا افتراض لبنود قبل الاستلام. في `SENT` فقط، وبعد انتهاء المسح وعدم وجود تسوية معلّقة، مرّر هوية التبويب الجديد `PosBasket.uuid` وقائمته `listId` إلى `portal_claim_cart(p_session,p_uuid,p_sale_uuid,p_list)`. عند `ERP23 / PRICE_LIST_NOT_ALLOWED` أوقف التعبئة وأظهر رفض القائمة دون استبدال صامت. لا تعِد استخدام تبويب مشغول. عند انقطاع الرد أعد المطابقة بنفس الوردية والهويتين والقائمة، مع توقع إعادة حساب السعر، دون إنشاء تبويب ثانٍ.
4. استعد الزبون والملاحظات من `cart` وطابق كل عنصر في `items` عبر `product_id,variant_id` و`quantity` المطلوبة. اعرض `availability_warning` لمستودع نقطة البيع و`other_warehouse_has_stock` لكل بند قبل الدفع. لا تعيد دالة الاستلام رصيد المخزون أو `unit_price`.
5. في `CLAIMED` للمستلم نفسه افتح التبويب المرتبط. إذا تعذرت تعبئته أبقِ الطلب قابلاً للاسترداد أو التحرير من الاستلام. `portal_release_cart(p_session,p_uuid)` بعد تأكيد يعيده إلى `SENT`. `portal_return_cart(p_session,p_uuid,p_reason)` يعيده `RETURNED` بسبب إلزامي 1–300 حرف يراه الموظف. لا تغلق التبويب قبل تأكيد النتيجة ولا تسمح بالدفع بعد تحريره.
6. حوار السبب عبر `showTransactionDialog` و`EntityEditor` و`AppFieldShell`. تمرير واحد و`footerSummary` برقم الطلب، إلغاء وتأكيد ثابتان. `REASON_REQUIRED` يبقي النص. امنع الخروج أثناء الحفظ واحرس السبب المعدّل. بعد انقطاع الرد أعد التحقق من الملكية قبل إجراء آخر.
7. تُحفظ حراسة `sales.post` و`finance.payments` مع `sales.create` وملكية الوردية في `PosController.submit`. الدفع يبقى عبر `pos_checkout` المعتاد بنفس UUID، والسعر النهائي للخادم. وحده ترحيل `sales` إلى `POSTED` يحقق `CONVERTED`. حذف المسودة المرتبطة أو إغلاق الوردية قبل الدفع يعيدان الطلب حسب trigger العقد. لا تحرّر طلباً أثناء دفع معلّق ولا تفترض نجاحه محلياً.

## استكمال التبويب قبل الدفع

- عبر [PosRepository.catalog](../../lib/app/features/pos/data/pos_repository.dart) يستدعي الكاشير `pos_catalog_lookup` مرة لكل منتج مميّز ثم يتابع صفحاته. استخدم `p_session` و`p_list` نفسيهما، و`p_query=''` و`p_barcode=false` و`p_available=false` لإبقاء النافد، و`p_product=product_id` و`p_invoice_currency` من التبويب.
- ابدأ بـ`p_offset=0` وزد 60 مع كل صفحة كاملة مرتبة بالاسم و`variant_id` حتى العثور على كل الأصناف المطلوبة للمنتج أو تلقي أقل من 60 صفاً. لا تتجاوز 10000. عند بلوغ الحد أو فشل الصفحة بيّن نقص التحميل وأتح إعادة المحاولة دون تكرار الاستلام.
- يبني المستودع [PosVariant](../../lib/app/features/pos/domain/pos_models.dart) من الصف المطابق بـ`variant_id`. اقرأ `available` و`unit_price` من POS فقط، مع حفظ كمية الطلب منفصلة. الصنف المفقود بعد اكتمال الصفحات يبقى ظاهراً بتنبيه «غير قابل للإضافة». لا تُسقط بنداً أو تضع صفراً بدل السعر. تحقّق من الوردية والتبويب قبل تطبيق الرد، ولا تكرر البنود عند الاستعادة.

## تفسير مقارنة السعر

يقارن الخادم السعر الحالي لقائمة التبويب بـ`seen_unit_price` بعملة الطلب `cart.currency_id`. يعرض POS السعر المرصود مع `seen_currency_id` وسعر البيع مع عملته. لا يحسب العرض التحويل أو الفرق بنفسه. يعود السعر الملزم عند حفظ مسودة POS عبر `pos_save_draft` في المسار المعتاد.

| `price_compare` | معنى `price_changed` والإجراء |
|---|---|
| `SAME_CURRENCY` | نفس العملة. اعرض تنبيه التغير عند `true` فقط. |
| `CONVERTED` | تم التحويل خادمياً إلى عملة الطلب. قد ينشأ فرق من سعر الصرف وحده. |
| `NO_RATE` | `null`، تنبيه محايد «تعذر التحقق من السعر لغياب سعر الصرف». |
| `NO_PRICE` | `null`، تنبيه محايد لنقص السعر الحالي أو المرصود. |

لا تعامل `null` في الصندوق أو الاستلام كثبات للسعر أو كتغيّر مؤكد. اختبر الأوضاع الأربعة، واختلاف عملة الفاتورة عن الطلب، وصنفاً نافداً في الصفحة الثانية، وصنفاً أُلغي تفعيله، ورفض القائمة.

**اختبار القبول والفشل** `NO_OPEN_SESSION/BRANCH_MISMATCH` يوقفان الصندوق. `CART_NOT_FOUND/CART_ALREADY_CLAIMED/CART_NOT_CLAIMABLE/CART_EXPIRED/CART_NOT_CLAIMED_BY_YOU` تعيد تحديثه دون تعبئة. `SALE_UUID_IN_USE` يتطلب مطابقة التبويب قبل أي محاولة. اختبر كاشيرين، ضياع الرد وإعادة التشغيل، فرق السعر ونفاد قطعة وإرجاعها، وحفظ السلة السابقة دون تغيير.

**مرجع Core** · [pos_layout.dart](../../lib/app/core/presentation/widgets/pos_layout/pos_layout.dart) · [pos_layout_test.dart](../../test/core/presentation/widgets/pos_layout_test.dart) يحدد سلوكاً مرجعياً، ويظل اختبار الشاشة نفسها مؤجلاً للتنفيذ.

## قرارات القدرات

| Capability | Yes/No | Reason (one line) |
|---|---|---|
| Header count | Yes | showCount لإجمالي الصندوق بعد تأكيد total، وsent_count لزر POS. |
| Statistics/KPIs | Yes | statsBuilder وListStatsBar.standard للإجمالي والمنتظر بعد تثبيت النطاق. |
| Search | Yes | showSearch لرقم الطلب بعد دعم الخادم، معلّق حالياً. |
| Filters / clear chips | No | لا فلاتر في مسودة الصندوق، النطاق محدد بالوردية. |
| Sort | Yes | CrudSortConfig للوقت والرقم مع uuid بعد دعم الباك. |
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
| Refresh | Yes | PagedListCubit.refresh وزر وتحديث دوري منضبط بالوردية. |
| Branch/role access | Yes | AccessSnapshot وحارس POS والتحقق من الوردية والفرع في الخادم. |
| Currency/units | Yes | Money لسعر POS بعملة التبويب والسعر المرصود بعملته. |
| Open detail | Yes | onRowTap لفتح AppDetailsPanel ثم تبويب المستلم فقط. |
| Detail identity / status | Yes | AppBadge للملكية والحالة مع الرقم اليومي. |
| Detail sections / tabs | Yes | AppDetailsPanel لسياق الطلب وPosLayout للبنود بعد الاستلام. |
| Related records / usage | Yes | PosController يربط الطلب بالتبويب وPosRepository.catalog يستكمل الأصناف. |
| Breadcrumb / back | Yes | إغلاق اللوحة يعيد التركيز لزر الصندوق في PosWorkspacePage. |
| Confirmation + dirty | Yes | EntityEditor للسبب وتأكيد التحرير وحراسة التسوية المعلّقة. |
| Entity selection | No | لا مرجع كيان للاختيار أو مصدر جديد للنشر. |
| Responsive phone/tablet/desktop | Yes | ScreenEngine وقيود اللوحة وفق المخطط أعلاه لمنع قصّ الإجراء. |
| RTL/LTR, language | Yes | AppKey بالعربية والإنكليزية ومحاذاة اتجاهية وعزل الأرقام. |
| Theme/density/accessibility | Yes | context.ui والثيمان مع تكبير النص وتركيز ظاهر وتسميات للمس. |
| Report period/totals/drill-down | No | لا تحليل دوري أو حفر في تقرير. |
| Wizard progress/resume | No | لا خطوات معالج متتابعة. |
