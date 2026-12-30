# S3 · مسح الباركود — Screen Design Brief

P3 · إجراء قراءة سياقي من `portalCatalog` على `/sales-portal` · `widgets/scan_panel.dart`. لا رابط مستقل.

[تقرير P0 والعقد والضوابط المشتركة](sales-portal-P0-ui-report.md) · المراجع هو مالك المشروع · بانتظار الاعتماد، دون استثناء معتمد.

هدف الموظف الوصول من زر المسح إلى [S2](sales-portal-S2.md) بصنف محدد. هذه عملية التقاط وبحث ضمن فهرس S1، لا نموذج حفظ أو قائمة أخرى. تتبع `sales_portal.access` ونطاق الفرع، وتتوقف تماماً في وضع العميل.

## مسار الإدخال

| الجهاز | ترتيب العناصر والسلوك |
|---|---|
| الموبايل | ورقة آمنة بعنوان وإغلاق، معاينة كاميرا، تعليمات قصيرة، حقل بديل عند الرفض، ونتيجة نصية فوق لوحة المفاتيح. |
| التابلت | لوحة يمكن إغلاقها فوق الكتالوج، المعاينة ثم حقل القارئ والنتيجة. في الوضع الأفقي يبقى زر الإغلاق مرئياً. |
| اللابتوب | حقل قارئ USB أو Bluetooth مركّز قرب البحث وتعليمات Enter وخطأ تحته. لا كاميرا في تطبيق Windows. |

- `AppScanInput` مع منفذ `ScanService` و`onScan` و`continuousScan=false` للمسح الواحد. استخدم قدرات الخدمة و`AppCameraScanPanel` عبر المكوّن. كاميرا الويب عبر HTTPS وإذن المتصفح. لا وصول مباشر للمحوّل أو فتح كاميرا بلا طلب.
- يحتفظ S1 باستعلامه. اقبل الباركود كنص مع الأصفار الأولى. امنع سباق الكاميرا وEnter بتعطيل الإدخال أثناء الطلب. لا تُرسل قيمة فارغة. أوقف الالتقاط عند تغطية اللوحة أو إغلاقها وأعد التركيز لزر المسح عند الإلغاء.
- `portal_scan(p_branch,p_barcode,p_audience)` للموظف. عند `found=true` انقل `product_id,variant_id,product_color_id,size_id` إلى S2 وطابقها قبل عرض الإضافة بضغطة. لا تضع `barcode` في الرابط أو السجلات ولا تضف بمجرد المسح.
- `found=false` يعرض «لم نجد الصنف» مع إعادة المسح وبحث S1. افصل رفض الكاميرا عن خطأ الاتصال. عند الفشل أعد التركيز، وعند فقد الصلاحية أزل النتيجة وأغلق اللوحة.

**اختبار القبول** قارئ يرسل Enter مرتين، رمز مجهول أو غير فعال، رفض الإذن، إغلاق أثناء طلب ثم فتح جديد، تغيير الفرع، وعدم فتح صفحتي تفاصيل. يلزم جهاز فعلي للقارئ والكاميرا.

**مرجع Core** · [app_scan_input.dart](../../lib/app/core/presentation/widgets/app_scan_input/app_scan_input.dart) · [app_scan_input_test.dart](../../test/core/presentation/widgets/app_scan_input_test.dart) يحدد سلوكاً مرجعياً، ويظل اختبار الشاشة نفسها مؤجلاً للتنفيذ.

## قرارات القدرات

| Capability | Yes/No | Reason (one line) |
|---|---|---|
| Header count | No | لا مجموعة مرقمة في هذا السياق. |
| Statistics/KPIs | No | المهمة فردية بلا مؤشرات تجميعية. |
| Search | Yes | AppScanInput.onScan للبحث بباركود واحد. |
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
| Add / quick create | No | لا إنشاء لكيان من هنا. |
| Edit | No | لا محرر سجلات في هذا المسار. |
| Duplicate | No | نسخ الهوية أو السياق غير مطلوب. |
| Delete | No | لا عقد لحذف سجل. |
| Archive / activate / deactivate | No | لا دورة تفعيل لكيان هنا. |
| Per-row actions | No | لا أفعال صف مستقلة. |
| Export | No | لا عقد استخراج مأذون. |
| Printing | No | المخرجات على الشاشة فقط في V1. |
| Empty without filters | No | لا مجموعة سجلات أولية. |
| No results | Yes | found=false يعيد التركيز إلى AppScanInput. |
| Loading | Yes | enabled يمنع إدخالاً ثانياً مع AppLoadingIndicator. |
| Error / retry / stale | Yes | MessageViewWidgets للخطأ مع إعادة مسح أو حقل بديل. |
| Refresh | No | لا حاجة لاستعلام تحديث مستقل. |
| Branch/role access | Yes | AccessSnapshot للفرع ثم تحقق الخادم لكل فعل. |
| Currency/units | No | لا مبالغ أو وحدات معروضة. |
| Open detail | Yes | GoRouter إلى S2 فقط بعد found. |
| Detail identity / status | No | لا سجل مستقل له حالة. |
| Detail sections / tabs | No | لا أقسام تفاصيل كيان مستقل. |
| Related records / usage | No | لا علاقات إضافية مأذونة. |
| Breadcrumb / back | Yes | إغلاق اللوحة يعيد التركيز إلى S1 دون مسار مكرر. |
| Confirmation + dirty | No | القراءة وحدها لا تنتج تعديلات معلقة. |
| Entity selection | Yes | نتيجة ScanService تحدد مرشح الصنف فقط، لا سجل منتقٍ عام. |
| Responsive phone/tablet/desktop | Yes | ScreenEngine وقيود اللوحة وفق المخطط أعلاه لمنع قصّ الإجراء. |
| RTL/LTR, language | Yes | AppKey بالعربية والإنكليزية ومحاذاة اتجاهية وعزل الأرقام. |
| Theme/density/accessibility | Yes | context.ui والثيمان مع تكبير النص وتركيز ظاهر وتسميات للمس. |
| Report period/totals/drill-down | No | لا تحليل دوري أو حفر في تقرير. |
| Wizard progress/resume | No | لا خطوات معالج متتابعة. |
