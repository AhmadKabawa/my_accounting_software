# S9 · إعدادات البوابة — Screen Design Brief

P7 · `portalSettings` — `/sales-portal/settings` · إعدادات فرع · `pages/settings_page.dart`.

[تقرير P0 والعقد والضوابط المشتركة](sales-portal-P0-ui-report.md) · المراجع هو مالك المشروع · بانتظار الاعتماد، دون استثناء معتمد.

من رأس S1 يراجع المدير سياسة الفرع المختار ويحفظ التغييرات دفعة واحدة. تعرض وجهة الإدارة لصاحب `sales_portal.settings`، وتحتاج القراءة `sales_portal.access`. لا يستلزم استهلاك السياسات داخل الكتالوج فتح صفحة الإدارة. لا كتابة دون `can_edit` وحق الكتابة للفرع وصلاحية الإعدادات.

## ترتيب الصفحة

| الجهاز | التخطيط |
|---|---|
| الموبايل | مسار واسم الفرع، مجموعات عمودية. الشرح تحت العنوان والحقل في سطر مستقل. يظل إجراء الحفظ في المتناول مع لوحة المفاتيح. |
| التابلت | جسد مركزي، مفتاح وشرح في صف قابل للالتفاف، الحقول الرقمية قصيرة، الأفعال في نهاية القراءة. |
| اللابتوب | عرض `SettingsPageTemplate` المقيد، حقول مترابطة متجاورة حيث تتسع، وحفظ وإلغاء بحجم المحتوى. |

`scope` يثبت الفرع مع المسار، و`AppPageSection` يفصل المخزون وعرض العميل وعمر الطلب. `AppText` يشرح أثر كل قيمة. `AppSwitch` للمنطقي و`AppTextField` للأعداد ومنتقٍ ثابت للتعدادات. لا تبويبات أو نسخ أو تبديل فرع محلي أو استعادة افتراضية أو سجل تغييرات بلا عقد.

| المجموعة والمفتاح دون `portal.` | القيم في المسودة | الافتراضي الخادمي | ما يراه المدير |
|---|---|---|---|
| المخزون · `stock_display` | `exact / level / hidden` | `exact` | رقم أو مستوى أو حجب في الفرع والفروع المتاحة |
| المخزون · `low_stock_threshold` | 0–1000 | 3 | حد المستوى القليل للمتوفر الموجب حتى الحد |
| المخزون · `other_branches` | منطقي | `true` | تفعيل الاستعلام لمن يملك الصلاحية |
| المخزون · `show_unavailable` | منطقي | `true` | إظهار النافد في الكتالوج |
| العميل · `customer_mode_price` | منطقي | `true` | ظهور السعر للزبون |
| العميل · `customer_mode_stock` | `level / hidden` | `level` | مستوى أو إخفاء، دون رقم دقيق |
| الطلب · `order_expiry_hours` | 1–168 ساعة | 12 | مهلة الطلب المرسل غير المستلم |

## القراءة والحفظ

- `portal_settings_get(p_branch)` يعيد `branch_id,values,can_edit,updated_at`. تظهر القيم الفعلية بعد أولوية BRANCH ثم GLOBAL. لا استنتاج لمصدر كل تجاوز من قيمته، ولا توريث من USER. القيم أعلاه مرجع للعقد وليست بدائل محلية عند الفشل.
- عند تحميل أو رد ناقص أو قيمة مجهولة امنع الحفظ واعرض إعادة القراءة. إذا كانت القراءة مأذونة و`can_edit=false` تظهر القيم للقراءة فقط مع سبب. عند زوال الوصول امسحها. لا تغيّر الحقول الأخرى تلقائياً بتبديل مفتاح.
- قارن بالنسخة المقروءة، اعرض أخطاء المدى قرب الحقل وأكّد أثر تغيير الرؤية أو المهلة. `portal_settings_save(p_branch,p_values,p_expected_updated_at)` للتغييرات فقط بطابع القراءة. حفظ ذري للفرع. فعّل `dirty,saving,saveEnabled,onSave,onCancel,onDiscard` حسب الحالة. لا تعتبر النقر حفظاً.
- عند النجاح اعتمد القيم والطابع المعادين وحدّث شاشات الفرع. عند `SETTINGS_CHANGED` أو غموض النتيجة أعد القراءة وقارن دون طمس المسودة أو إعادة تلقائية. عند `SETTINGS_UNKNOWN_KEY/SETTINGS_INVALID_VALUE` أبقِ الإدخال وبيّن ما تعذر حفظه. احرس الرجوع وتغيير الفرع قبل ترك تعديلات.

**اختبار القبول** تحقق من المفاتيح السبعة وحدود الأعداد والقيم غير المعروفة، صلاحية قراءة فقط، فرعين مختلفين، تعديلين متزامنين، منع حفظ مكرر، واستمرار القيم وأثر الإخفاء في S1 وS2 وS7 بعد إعادة الفتح.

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
| Central field visibility | Yes | values مصدر مركزي لرؤية السعر والمخزون عبر شاشات الفرع. |
| Mode persistence | No | لا تبديل بين أنماط محفوظة. |
| Selection | No | لا عملية على مجموعة صفوف. |
| Bulk actions | No | لكل عملية نطاق فردي. |
| Add / quick create | No | لا إنشاء لكيان من هنا. |
| Edit | Yes | SettingsPageTemplate.onSave لتعديل السياسة بصلاحية منفصلة. |
| Duplicate | No | نسخ الهوية أو السياق غير مطلوب. |
| Delete | No | لا عقد لحذف سجل. |
| Archive / activate / deactivate | No | لا دورة تفعيل لكيان هنا. |
| Per-row actions | No | لا أفعال صف مستقلة. |
| Export | No | لا عقد استخراج مأذون. |
| Printing | No | المخرجات على الشاشة فقط في V1. |
| Empty without filters | Yes | emptyState عند غياب القيم مع منع الحفظ وإعادة الجلب. |
| No results | No | لا بحث أو تصفية. |
| Loading | Yes | SettingsPageTemplate.state وsaving للقراءة والكتابة. |
| Error / retry / stale | Yes | onRetry للقراءة واحتفاظ بالمدخلات عند رفض الحفظ. |
| Refresh | Yes | إعادة الجلب من settings_get بعد تعارض النسخة. |
| Branch/role access | Yes | AccessSnapshot للفرع ثم تحقق الخادم لكل فعل. |
| Currency/units | No | لا مبالغ، وحدتا الحد والساعات موضحتان في الحقول دون تحويل. |
| Open detail | No | لا وجهة تفصيل إضافية. |
| Detail identity / status | Yes | scope وAppText يحددان الفرع وحالة التحرير والحفظ. |
| Detail sections / tabs | Yes | AppPageSection لثلاث مجموعات مترابطة دون تبويبات. |
| Related records / usage | No | لا علاقات إضافية مأذونة. |
| Breadcrumb / back | Yes | AppBreadcrumb وGoRouter للعودة إلى الأب المصرّح. |
| Confirmation + dirty | Yes | dirty وonDiscard وتأكيد أثر تغيير السياسات. |
| Entity selection | No | الفرع من سياق الدخول والقيم تعداد ثابت، لا منتقٍ لكيان. |
| Responsive phone/tablet/desktop | Yes | ScreenEngine وقيود اللوحة وفق المخطط أعلاه لمنع قصّ الإجراء. |
| RTL/LTR, language | Yes | AppKey بالعربية والإنكليزية ومحاذاة اتجاهية وعزل الأرقام. |
| Theme/density/accessibility | Yes | context.ui والثيمان مع تكبير النص وتركيز ظاهر وتسميات للمس. |
| Report period/totals/drill-down | No | لا تحليل دوري أو حفر في تقرير. |
| Wizard progress/resume | No | لا خطوات معالج متتابعة. |
