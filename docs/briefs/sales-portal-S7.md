# S7 · وضع عرض العميل — Screen Design Brief

P7 · وضع مقيد لصفحتي `portalCatalog` و`portalProduct` فقط · `widgets/customer_mode_guard.dart` مقترح داخل البوابة.

[تقرير P0 والعقد والضوابط المشتركة](sales-portal-P0-ui-report.md) · المراجع هو مالك المشروع · بانتظار الاعتماد، دون استثناء معتمد.

يعرض الموظف المنتجات للزبون من [S1](sales-portal-S1.md) أو [S2](sales-portal-S2.md) ضمن حسابه وفرعه مع `sales_portal.access`. لا مسار عام أو صلاحية زبون مستقلة. يرث الوضع تصنيف فهرس القراءة وتفاصيل الكيان مع القيود أدناه. الدخول والخروج عمليتان قصيرتان محليتان.

## ترتيب العرض

| الجهاز | التصفح والتفاصيل | القفل والخروج |
|---|---|---|
| الموبايل | شبكة عمودين بصور أكبر، أدوات مسموحة بورقة، ثم معرض أعلى الاختيارات. لا تذييل إضافة. | زر خروج واضح، حوار PIN آمن بتمرير واحد فوق لوحة المفاتيح. |
| التابلت | شبكة 3–4 أعمدة مع فلاتر جانبية تُغلق، وصور وتفاصيل بعمودين. | حوار مركزي محدود العرض، عودة التركيز لزر الخروج بعد الإلغاء. |
| اللابتوب | شبكة 4–6 أعمدة وعمود فلاتر آمن، وتفاصيل بعمودين. تكبير الصور والخط بالمساحة المحررة من السلة. | تنقل بلوحة المفاتيح، لا يتجاوز Escape القفل. |

1. يحدّد الموظف PIN عند الدخول في `showTransactionDialog` مع `EntityEditor` وحقل مخفي وملخص أثر في `footerSummary` وإلغاء وتأكيد. إلغاء الدخول يبقي وضع الموظف. لا تضع الرمز في عنوان أو سجل أو تخزين مكشوف. هذا قفل واجهة فقط. تثبيت التطبيق على جهاز المتجر إجراء مكمّل.
2. قبل التسليم أغلق النوافذ والبحث السابق وافصل حالة الموظف وألغِ الطلبات. أعد تحميل `portal_catalog_products` و`portal_product_details` بـ`p_audience=customer` مع معرّف المنتج المصرّح فقط. لا تعِد استعمال صور الواجهة القديمة أو ذاكرة الأسعار أو نتائج الموظف ولو لحظة.
3. أخفِ الشريط الجانبي والسلة والعدّاد والزبون وطلباتي والمسح والإضافة والإعدادات والفروع الأخرى. لا طلبات للفروع أو الطلبات أو الزبائن. امنع الوصول لها بالرجوع والروابط المباشرة والاختصارات، بما فيها فتح رابط خارج البوابة في الجلسة المقفلة.
4. لا تعرض السعر عند `price=null` أو منع `customer_mode_price`. امنع الفرز والمدى والكشف عبر الخيارات في هذه الحالة. التوفر `level` أو `hidden` فقط وفق `customer_mode_stock` وإسقاط الخادم، دون أرقام في الشبكة أو الدلالات. لا تستدعِ `portal_catalog_facets` للعميل بصيغتها الحالية قبل تثبيت إسقاط آمن. لا ترجع إلى `staff` عند فشل القراءة.
5. الرجوع من المنتج يعود للكتالوج المقيد. الخروج يتطلب نجاح PIN ثم تحديث صلاحيات الموظف قبل استعادة سياقه. الخطأ أو الإلغاء يبقيان القفل. نسيان الرمز يؤدي إلى تسجيل الخروج من الحساب. عند فقد جلسة القفل أو تعذر إثباتها بعد إعادة التحميل، تكون العودة الآمنة عبر الدخول مجدداً.

**اختبار القبول** ابدأ ببيانات موظف ظاهرة ثم ادخل أثناء وصول استجابة قديمة. تحقّق من الشبكة وشجرة الدلالات والفلاتر مع كل نمط إخفاء. جرّب PIN خاطئاً وصحيحاً ورجوع المتصفح وإعادة التحميل وتسجيل الخروج، وتحقّق أن منع الاتصال لا يعيد شاشة الموظف.

**مرجع Core** · [app_form_dialog.dart](../../lib/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart) · [transaction_dialog_test.dart](../../test/core/presentation/widgets/transaction_dialog_test.dart) يحدد سلوكاً مرجعياً، ويظل اختبار الشاشة نفسها مؤجلاً للتنفيذ.

## قرارات القدرات

| Capability | Yes/No | Reason (one line) |
|---|---|---|
| Header count | Yes | showCount لعدد المنتجات المنشورة المطابقة فقط. |
| Statistics/KPIs | Yes | statsBuilder لعدّادات آمنة من الخادم، تتطلب حسم الملخص عند الإخفاء. |
| Search | Yes | showSearch على استعلام customer جديد منفصل. |
| Filters / clear chips | Yes | filterControls وactiveFilters بعد توفير facets آمنة للعميل. |
| Sort | Yes | CrudSortConfig للاسم والأحدث، والسعر عند السماح فقط. |
| Paging / page-size | Yes | PagedQuery مستقل لجمهور العميل. |
| Table | No | لا مقارنة بين سجلات. |
| Cards | No | لا سجلات تستدعي cardBuilder. |
| Grid | Yes | gridBuilder للمنتجات مع صور أوضح. |
| View switching | No | مهمة واحدة، لا مجموعات بيانات بديلة. |
| Central field visibility | Yes | إسقاط customer يحكم كل مواضع السعر والمخزون. |
| Mode persistence | No | لا تبديل بين أنماط محفوظة. |
| Selection | No | لا عملية على مجموعة صفوف. |
| Bulk actions | No | لكل عملية نطاق فردي. |
| Add / quick create | No | لا إضافة منتجات للسلة أو إنشاء سجلات في العرض. |
| Edit | No | لا محرر سجلات في هذا المسار. |
| Duplicate | No | نسخ الهوية أو السياق غير مطلوب. |
| Delete | No | لا عقد لحذف سجل. |
| Archive / activate / deactivate | No | لا دورة تفعيل لكيان هنا. |
| Per-row actions | No | فتح S2 فقط، كل إجراءات الموظف محجوبة. |
| Export | No | لا عقد استخراج مأذون. |
| Printing | No | المخرجات على الشاشة فقط في V1. |
| Empty without filters | Yes | CrudEmptyState عند عدم وجود منتجات مسموحة. |
| No results | Yes | clearFilters دون الاستعانة بمعايير الموظف. |
| Loading | Yes | CrudListStateView وDetailPageTemplate بعد إفراغ البيانات السابقة. |
| Error / retry / stale | Yes | onRetry يعيد الطلب بالجمهور نفسه فقط. |
| Refresh | Yes | PagedListCubit.refresh مع customer دائماً أثناء القفل. |
| Branch/role access | Yes | AccessSnapshot للفرع ثم تحقق الخادم لكل فعل. |
| Currency/units | Yes | AppBatchedMoneyText للسعر المأذون فقط، دون كميات. |
| Open detail | Yes | onRowTap يفتح S2 المقيدة. |
| Detail identity / status | Yes | AppDetailHeader لهوية المنتج والتوفر المسموح. |
| Detail sections / tabs | Yes | AppPageSection للصورة والمعلومات دون علاقات الموظف. |
| Related records / usage | No | لا علاقات إضافية مأذونة. |
| Breadcrumb / back | Yes | GoRouter وAppBreadcrumb محصوران في S1 وS2. |
| Confirmation + dirty | Yes | EntityEditor لتأكيد القفل وفكّه محلياً دون تجاوز بالرجوع. |
| Entity selection | Yes | CoreEntityPickerField لخيارات كتالوج آمنة فقط بعد تثبيت العقد. |
| Responsive phone/tablet/desktop | Yes | ScreenEngine وقيود اللوحة وفق المخطط أعلاه لمنع قصّ الإجراء. |
| RTL/LTR, language | Yes | AppKey بالعربية والإنكليزية ومحاذاة اتجاهية وعزل الأرقام. |
| Theme/density/accessibility | Yes | context.ui والثيمان مع تكبير النص وتركيز ظاهر وتسميات للمس. |
| Report period/totals/drill-down | No | لا تحليل دوري أو حفر في تقرير. |
| Wizard progress/resume | No | لا خطوات معالج متتابعة. |
