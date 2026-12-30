# S4 · سلة الموظف — Screen Design Brief

P5 · `portalCart` — `/sales-portal/cart` أو `/sales-portal/cart/:uuid` · مستند مركّب · `pages/cart_page.dart`.

[تقرير P0 والعقد والضوابط المشتركة](sales-portal-P0-ui-report.md) · المراجع هو مالك المشروع · بانتظار الاعتماد، دون استثناء معتمد.

يجهّز صاحب الطلب سلة مستقلة ثم يعطي الزبون رقم الطلب. يلزم `sales_portal.access` و`sales_portal.order` وحق الكتابة في الفرع. يدخل من S1 أو S2 أو [طلباتي](sales-portal-S6.md). يفتح الرابط المحفوظ عبر `portal_my_carts` بالـ`uuid` و`include_items=true`. تبقى الطلبات المقفلة للقراءة.

## المخطط الأولي

| القسم | الموبايل | التابلت | اللابتوب |
|---|---|---|---|
| السياق | صفحة كاملة من زر العدّاد، رجوع وحالة وسلة جديدة | لوحة جانبية تغطي جزءاً من الكتالوج عند الضيق | لوحة ثابتة بجوار المنتجات عند الفتح |
| البنود | صورة واسم ثم لون ومقاس وسعر ثم كمية وحذف | بطاقة مختصرة لكل صنف وأزرار كمية تلتف | صفوف مصطفّة، الصورة والهوية ثم الكمية والسعر والحذف |
| أسفل البنود | اختيار الزبون ثم الملاحظة داخل التمرير | زبون وملاحظة متتابعان | زبون وملاحظة ضمن عرض اللوحة |
| التذييل | المجموع التقريبي والعملة ثم إرسال فوق المنطقة الآمنة | ملخص وإرسال ثابتان | الملخص ثم زر بحجم المحتوى |
| نجاح الإرسال | رقم كبير وحالة ثم طلباتي | الرقم في مكان الملخص | الرقم والحالة وإجراء سلة جديدة |

إطار `AppPageBody` و`AppPageHeader` في الصفحة، و`AppDetailsPanel` مع `flexibleBody` و`footer` في اللوحة المحدودة. بنود `AppCard` وحقول `AppTextField` وإجراءات `AppRowActions`. جسم واحد يمرّر، والتذييل خارجه. تعيد الصيغتان استخدام حالة واحدة. البنود جزء من استبدال ذري لمستند واحد فلا تحتاج محرك قائمة مستقل أو `PosLayout`.

## الحفظ والإرسال

1. مفتاح محلي `uuid` ثابت للسلة الجديدة. تعرض `cart` الفرع و`status,order_no,return_reason,updated_at` و`customer` الاختياري من [S5](sales-portal-S5.md) و`note`. للبند `variant_id,product_id,product_name,sku,color,size,image_url,quantity,seen_unit_price,note`. لا تحوّل سعراً مجهولاً إلى صفر.
2. عدّل الكمية أو احذف بنداً مع تأكيد. `0 < quantity ≤ 9999` وبحد أقصى 200 بند دون تكرار الصنف. عند الفراغ ارجع للتصفح، ولا ترسل استبدالاً فارغاً. «سلة جديدة» بعد حفظ التعديلات أو تأكيد تركها تمنح هوية جديدة دون إلغاء المحفوظة.
3. `portal_save_cart(p_branch,p_uuid,p_header,p_items,p_expected_updated_at)` يستبدل البنود كاملة للمالك فقط في `OPEN/RETURNED` ويعيد `OPEN`. أرسل `customer_id?,note?` و`variant_id,quantity,note?` دون سعر. تسلسل الحفظ يحمي النسخة. بعد تغيير اعرض انتظار تحديث الملخص، واستعمل `approx_total,currency_id` من الرد مع `price_list_id` سياقاً. لا خصم أو حجز أو قبض.
4. «إرسال للكاشير» يثبّت التغييرات أولاً ثم `portal_send_cart(p_uuid)` مرة واحدة للسلة الصالحة. يقبل الخادم `OPEN/RETURNED`. أظهر `order_no` اليومي للفرع و`sent_at,expires_at` والحالة الفعلية. اربط `UNAVAILABLE/INSUFFICIENT` بالبند دون أرقام، ولا تحجب نجاح الإرسال أو تعِد الإرسال بسبب التحذير.
5. عند فشل الحفظ احتفظ بالمدخلات. اربط `CART_EMPTY,DUPLICATE_ITEM,VARIANT_NOT_SELLABLE,QUANTITY_INVALID,CUSTOMER_INVALID` بموضع التصحيح. عند `CART_CHANGED,CART_NOT_EDITABLE,CART_NOT_SENDABLE` اعرض إعادة القراءة دون الكتابة فوق نسخة أحدث. بعد انقطاع الرد طابق الهوية والحالة قبل أي محاولة، وإعادة الإرسال بالهوية نفسها قد تعيد `SENT/CLAIMED/CONVERTED`.

**اختبار القبول** تعديل مُعاد ثم إرسال، حذف آخر بند، حد البنود والكمية، فشل حفظ يمنع الإرسال، ضغطتان ورد مفقود ينتجان رقماً واحداً، وعدم حمل سلة فرع إلى آخر.

**مرجع Core** · [app_details_panel.dart](../../lib/app/core/presentation/widgets/app_details_panel/app_details_panel.dart) · اللوحة لعناصر المستند والتحقق من `flexibleBody` و`footer`، مع مراجعة حراسة السلة والتمرير في اختبارات التنفيذ.

## قرارات القدرات

| Capability | Yes/No | Reason (one line) |
|---|---|---|
| Header count | No | لا مجموعة مرقمة في هذا السياق. |
| Statistics/KPIs | No | المهمة فردية بلا مؤشرات تجميعية. |
| Search | No | لا مجموعة مستقلة للبحث. |
| Filters / clear chips | No | لا استعلام متعدد الشروط. |
| Sort | No | تسلسل الحقول يتبع المهمة. |
| Paging / page-size | No | محتوى واحد محدود. |
| Table | No | لا مقارنة بين سجلات. |
| Cards | No | لا سجلات تستدعي cardBuilder. |
| Grid | No | لا مجموعة صور لنتائج متعددة. |
| View switching | No | مهمة واحدة، لا مجموعات بيانات بديلة. |
| Central field visibility | No | لا سياسة مستقلة لتخصيص الحقول. |
| Mode persistence | No | لا تبديل بين أنماط محفوظة. |
| Selection | No | لا عملية على مجموعة صفوف. |
| Bulk actions | No | لكل عملية نطاق فردي. |
| Add / quick create | Yes | AppButton لسلة جديدة بهوية مستقلة بعد حراسة التغييرات. |
| Edit | Yes | حقول الكمية والملاحظة عبر Cubit السلة في OPEN وRETURNED. |
| Duplicate | No | نسخ الطلب يعرضه لتكرار الإرسال. |
| Delete | No | لا حذف للطلب، إزالة بند تعديل قبل الحفظ فقط. |
| Archive / activate / deactivate | No | لا دورة تفعيل لكيان هنا. |
| Per-row actions | Yes | AppRowActions لإزالة بند مسموح وتعديل كميته. |
| Export | No | لا عقد استخراج مأذون. |
| Printing | No | المخرجات على الشاشة فقط في V1. |
| Empty without filters | Yes | AppEmptyState للعودة إلى المنتجات مع منع إرسال الفراغ. |
| No results | No | لا بحث أو تصفية. |
| Loading | Yes | AppLoadingIndicator أثناء القراءة مع تعطيل الإجراء المتعارض. |
| Error / retry / stale | Yes | MessageViewWidgets مع إعادة المحاولة في النطاق نفسه فقط. |
| Refresh | Yes | إعادة الجلب بالهوية للمصالحة بعد تعارض النسخة. |
| Branch/role access | Yes | AccessSnapshot للفرع ثم تحقق الخادم لكل فعل. |
| Currency/units | Yes | AppMoneyDisplayBatch وAppBatchedMoneyText لسعر العرض والإجمالي التقريبي. |
| Open detail | No | لا وجهة تفصيل إضافية. |
| Detail identity / status | Yes | AppPageHeader لهوية السلة وحالتها وسبب الإرجاع. |
| Detail sections / tabs | Yes | AppCard للبنود ثم الزبون والملخص في مسار واحد. |
| Related records / usage | Yes | فتح S5 لربط زبون اختياري فقط. |
| Breadcrumb / back | Yes | AppBreadcrumb وGoRouter للعودة إلى الأب المصرّح. |
| Confirmation + dirty | Yes | UnsavedChangesGuard وتأكيد الإزالة ومنع تكرار الإرسال. |
| Entity selection | Yes | CoreEntityPickerField في S5، وvariant_id من S2 دون منتقٍ عام للطلب. |
| Responsive phone/tablet/desktop | Yes | ScreenEngine وقيود اللوحة وفق المخطط أعلاه لمنع قصّ الإجراء. |
| RTL/LTR, language | Yes | AppKey بالعربية والإنكليزية ومحاذاة اتجاهية وعزل الأرقام. |
| Theme/density/accessibility | Yes | context.ui والثيمان مع تكبير النص وتركيز ظاهر وتسميات للمس. |
| Report period/totals/drill-down | No | لا تحليل دوري أو حفر في تقرير. |
| Wizard progress/resume | No | لا خطوات معالج متتابعة. |
