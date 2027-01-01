# S2 · تفاصيل المنتج — Screen Design Brief

P3 · `portalProduct` — `/sales-portal/products/:productId` · تفاصيل كيان · `pages/product_details_page.dart`.

[تقرير P0 والعقد والضوابط المشتركة](sales-portal-P0-ui-report.md) · المراجع هو مالك المشروع · بانتظار الاعتماد، دون استثناء معتمد.

يحدّد الموظف الصنف الصحيح من [الكتالوج](sales-portal-S1.md) أو المسح. القراءة بـ`sales_portal.access`. من رابط مباشر تحقّق من المعرّف والفرع قبل الطلب. عند العودة استعد فلاتر S1 وموضع البطاقة. لا دخول إلى محرر الكتالوج الإداري.

## المخطط الأولي

| الترتيب | الموبايل | التابلت | اللابتوب |
|---|---|---|---|
| السياق | مسار ثم اسم وحالة وسعر | رأس موحّد فوق العمودين | هوية وسعر وإجراءات مسموحة فوق العمودين |
| بداية القراءة | معرض أعلى الصفحة ومصغرات | عمود الصور أولاً | معرض ومصغرات في عمود البداية |
| الاختيار | ألوان ثم مقاسات ثم توفر الفرع تحت الصور | العمود الثاني للاختيارات والتوفر | العمود الثاني للاختيارات والتوفر والفروع |
| المعلومات | وصف وخامات وأقمشة وعناية وخصائص متتابعة | بعد الاختيارات، تلتف الحقول حسب الحيز | حقول مزدوجة عند اتساع اللوحة |
| الإجراء | إضافة مثبتة في المنطقة الآمنة خارج التمرير | إضافة قرب المقاس | إضافة قرب المقاس والسلة الجانبية عند فتحها |

`DetailPageTemplate` للمسار والحالات، `AppDetailHeader` للهوية والمبلغ والحالة، `AppPageSection` للمعرض والاختيارات، `AppDetailFields` للخصائص. استعمل منطقة محتوى واحدة تضم عمودي العرض عند الاتساع. إذا ضاقت اللوحة تُكدّس الصور فوق الخيارات. تذييل الهاتف في إطار الصفحة المحيط بالقالب دون تمرير متداخل. لا مرفقات أو سجل أحداث أو محرر لغيابها من الإسقاط.

## ربط البيانات بالقرار

- مسودة `portal_product_details(p_branch,p_product,p_audience)`. يعرض `product.id,name,brand,model_code,description,seasons,sports,genders,age_groups`. الخامات `materials.name,percentage` والعناية `care.name,icon,notes`. أخفِ المجموعات الغائبة ولا تضف وصفاً تخمينياً. **الفئة** تحتاج اسماً من العقد.
- اعرض `fabrics[{fabric_type_id,name,is_primary,notes}]` في قسم الأقمشة بعد نسب الخامات. يوفّر الخادم الأنواع الفعّالة من `product_fabrics` مع `fabric_types.name`، الأساسي أولاً ثم بالاسم. ميّز الأساسي نصياً، وأظهر الملاحظات عند وجودها. لا تنسب نسبة الخامة إلى نوع القماش. أخفِ القسم عند فراغه.
- ابدأ بصورة `images.is_primary` ثم طابق `product_color_id` مع `colors.name,hex,image_urls` و`images.url,alt`. عند غياب الصورة استخدم وصفاً بديلاً. عند تغيير اللون أعد مطابقة المقاس ولا تُبقِ صنفاً أو سعراً قديماً.
- رتّب `sizes` بحسب `sort_order`. الزوج `product_color_id,size_id` يحدد `variants.variant_id` و`sku,barcode,price.amount,currency_id,stock`. استعد التطابق الآتي من S3 أو S1، وإلا اعرض الاختيار دون افتراض مقاس. قبل الحسم لا تنسب سعر صنف عشوائي للمنتج.
- عطّل التركيبة غير الموجودة أو النافدة المثبتة مع سبب نصي. في `hidden` لا تخمّن النفاد أو الإتاحة. يلزم حسم إشارة الاختيار الآمنة وشكل السعر المحجوب من الباك. `price_list_id` سياق قراءة فقط.
- «الفروع الأخرى» تتطلب موظفاً مخوّلاً بـ`sales_portal.other_branches` و`other_branches_enabled` وصنفاً محدداً. افتح `AppDetailsPanel` عند الطلب مع `portal_branch_stock(p_branch,p_variant)`. اعرض `branch_id,branch_name,stock` حسب `mode`. `hidden` مع مصفوفة فارغة يعني حجباً. `OTHER_BRANCHES_DISABLED` يغلق الخيار. لا تحويل ولا استعلام مخزون عام.
- الإضافة مرة واحدة إلى [S4](sales-portal-S4.md) بعد P5 مع `order` وصنف صالح، دون كتابة عند فتح الصفحة. عرض العميل عبر [S7](sales-portal-S7.md) بعد P7.

**اختبار القبول** معرّف ناقص، `PRODUCT_NOT_FOUND`، منع، فشل مع إعادة، صور مفقودة، أقمشة متعددة أو فارغة وملاحظات طويلة، تبديل لون أثناء وصول رد الفروع، مقاس نافد، تطابق باركود قديم، وخفاء الأرقام عن العرض وقارئ الشاشة. لا تُسقط فشل الفروع على المنتج كله.

**مرجع Core** · [section_page_templates.part.dart](../../lib/app/core/presentation/widgets/app_page_template/section_page_templates.part.dart) · [section_page_templates_test.dart](../../test/core/presentation/widgets/section_page_templates_test.dart) يحدد سلوكاً مرجعياً، ويظل اختبار الشاشة نفسها مؤجلاً للتنفيذ.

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
| Central field visibility | Yes | p_audience وstock وother_branches_enabled تضبط الرؤية خادمياً. |
| Mode persistence | No | لا تبديل بين أنماط محفوظة. |
| Selection | No | لا عملية على مجموعة صفوف. |
| Bulk actions | No | لكل عملية نطاق فردي. |
| Add / quick create | Yes | AppButton يضيف الصنف إلى سلة الموظف في P5 فقط. |
| Edit | No | لا محرر سجلات في هذا المسار. |
| Duplicate | No | نسخ الهوية أو السياق غير مطلوب. |
| Delete | No | لا عقد لحذف سجل. |
| Archive / activate / deactivate | No | لا دورة تفعيل لكيان هنا. |
| Per-row actions | No | لا أفعال صف مستقلة. |
| Export | No | لا عقد استخراج مأذون. |
| Printing | No | المخرجات على الشاشة فقط في V1. |
| Empty without filters | Yes | DetailPageTemplate.emptyState لمنتج مفقود أو بلا أصناف مع رجوع. |
| No results | No | لا بحث أو تصفية. |
| Loading | Yes | DetailPageTemplate.state للمنتج وتقدم مستقل للفروع. |
| Error / retry / stale | Yes | onRetry للمنتج أو اللوحة مع تجاهل صنف سابق. |
| Refresh | Yes | إعادة قراءة التفاصيل عند تغيّر النطاق عبر Cubit المنتج. |
| Branch/role access | Yes | AccessSnapshot للفرع ثم تحقق الخادم لكل فعل. |
| Currency/units | Yes | AppBatchedMoneyText للسعر وسمات stock للكمية المأذونة. |
| Open detail | No | لا وجهة تفصيل إضافية. |
| Detail identity / status | Yes | AppDetailHeader للاسم والموديل وحالة الصنف. |
| Detail sections / tabs | Yes | AppPageSection حسب قرار الاختيار، دون تبويبات قصيرة. |
| Related records / usage | Yes | AppDetailsPanel لتوفر الصنف المصرّح به عند الطلب. |
| Breadcrumb / back | Yes | AppBreadcrumb وGoRouter للعودة إلى الأب المصرّح. |
| Confirmation + dirty | No | القراءة وحدها لا تنتج تعديلات معلقة. |
| Entity selection | Yes | عناصر اللون والمقاس من variants تختار variant_id للسلة، بلا إنشاء أو مصدر عام. |
| Responsive phone/tablet/desktop | Yes | ScreenEngine وقيود اللوحة وفق المخطط أعلاه لمنع قصّ الإجراء. |
| RTL/LTR, language | Yes | AppKey بالعربية والإنكليزية ومحاذاة اتجاهية وعزل الأرقام. |
| Theme/density/accessibility | Yes | context.ui والثيمان مع تكبير النص وتركيز ظاهر وتسميات للمس. |
| Report period/totals/drill-down | No | لا تحليل دوري أو حفر في تقرير. |
| Wizard progress/resume | No | لا خطوات معالج متتابعة. |

## Screen Design Brief · تحسين S2 بعد P8

- المسار نفسه وتفاصيل الكيان نفسها، مع إبقاء اختيارات الوصفة أعلاه. DetailPageTemplate للمسار والحالات وAppDetailHeader لمنطقة الصور والهوية والاختيارات. لا محرر أو تبويبات أو طباعة أو عدادات أو سجل. لا تغيير على Core أو الصلاحيات.
- الهاتف يعرض الهوية والسعر ثم معرضاً بمصغرات أفقية واختيارات وإضافة مثبتة للمخوّل. التابلت يستعمل عمودين متوازنين متى اتسعت اللوحة، والكمبيوتر يمنح الصورة مساحة أوسع وشريط مصغرات رأسياً. القياس داخل المساحة المتاحة بعد الشريط الجانبي. عند ضيقها تعود الأقسام للتتابع.
- AppImage وAppCard للمصغرات، AppColorSwatch مع أسماء وAppChipSelect للمقاسات. يظل تبديل اللون مبطلاً للمقاس. تعرض الأسعار باتساق العملة حسب إسقاط الخادم فقط، والمدى قبل الاختيار عند اكتمال الأسعار. يظهر SKU والباركود للموظف عند تطابق وحيد. AppPageSection وAppDetailFields للخصائص والخامات والعناية المفصولة عن الوصف. تُحذف الأقسام الفارغة.
- روابط منتجات مرتبطة في النهاية من PortalCatalogRepository.products بطلب واحد محدد بتصنيف المنتج وترتيب الأحدث، بالفرع والجمهور نفسيهما. حتى أربعة روابط بعد استبعاد الحالي والتكرار. لا نوع منتج في العقد ولا رجوع إلى staff. لا طلب عند غياب التصنيف، ولا حجب للتفاصيل عند فشل الاقتراحات. لا فهرس مستقل أو عمليات أو بحث هنا.
- الاختبارات على 360 و600 و900 و1200 و1366، RTL وLTR والثيمين، اختيار المصغرات واللون والمقاس وحالات الطلبات الثانوية. تعتمد المراجعة البصرية على أدلة الاختبارات ببيانات محلية فقط.
