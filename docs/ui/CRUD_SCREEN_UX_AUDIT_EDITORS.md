# المحررات والفلاتر والتحديد وخطة الإغلاق

[الجرد الرئيسي والسياق](CRUD_SCREEN_UX_AUDIT.md)

## 12. جرد محررات الكيانات — ما ثبت من المصدر

### 12.1 العقد المشترك

الملف `docs/ui/editors.md` يقرر lifecycle موحداً:
- `EntityEditor + EntityEditorConfig` للمحررات الجديدة أو `CrudEditorDialog + CrudEditorFields` للمحررات المتوافقة.
- `AppFormDialog` غلاف عرض وليس lifecycle مستقلاً.
- `FormSection`, `FormFieldRow`, `AppFieldWidth` لتنظيم الحقول.
- Dirty state يشمل non-text، busy يمنع الإغلاق/الإرسال المتكرر، أخطاء backend تبقى مع المدخلات، وإعادة المحاولة لا تعيد عملية غير آمنة.
- محرر مستقل لمستند متعدد الأسطر/المجاميع مسموح إذا كان فعلاً composite document، وليس لمجرد اختلاف بصري.

### 12.2 عينة فحص ملفات فعلية

| المحرر | التنفيذ المثبت | الحكم |
|---|---|---|
| Brand | `CrudEditorDialog`، `extraDirty` لحالة active، حقول مفصولة إلى Identity/Logo/Details sections | متوافق مع lifecycle؛ افحص helper text للشعار والوصف وslug بصرياً |
| Color | `CrudEditorDialog` | lifecycle موحد؛ نحتاج فحص الحقول الفعلية، التباين والمعاينة |
| Financial account | `EntityEditor`، `isDirty` بمقارنة snapshot، `EntityEditorOutcome`، `FormSection` | متوافق مع العقد؛ افحص الحقول الشرطية بحسب نوع الحساب |
| Bank | `EntityEditor`، `FormSection`, `FormFieldRow`, `AppFieldWidth`، inline hint لرمز البنك | مرجع جيد لشرح حقل غير بديهي |
| Cost | `EntityEditor` داخل غلاف `showAppFormDialog` | تم ترحيل lifecycle في UX-006 مع الحفاظ على قواعد التكاليف والمعاينة والحفظ |
| Party | sections مشتركة لبيانات الطرف/الشركة، صفوف هاتف وWhatsApp، widths | تقسيم جيد مبدئياً؛ افحص helper text والحقول حسب الدور والصلاحيات |

### 12.3 ما لا يمكن استنتاجه بعد

لم يُفحص كل محرر من الـ155 ملفاً؛ الرقم يشمل launchers, labels, helpers, field sections, editor dialogs ومحررات فرعية وليس 155 محرراً مستقلاً. الجرد الصحيح يكون على مستوى **كيان + نقطة إطلاق** لا بعدّ الملفات. العناصر التالية تحتاج فحصاً لكل كيان: حقول create مقابل edit، الحقول المطلوبة، helper text، lookup، conditional fields، validation، duplicate seed، dirty state، busy/close guard، صلاحيات الحفظ، وماذا يحدث بعد النجاح.

### 12.4 خريطة المحررات ذات الأولوية

| المجموعة | نقاط التدقيق |
|---|---|
| كتالوج أساسي | Brands, Colors, Categories, Product Types, Attributes, Option Sets: التبعية، الترجمة، الخيارات، الصور/الألوان |
| مقاسات | Size Systems, Groups, Sizes: parent scope، ترتيب المقاسات، حدود المدى |
| مالية | Banks, Bank Accounts, Cashboxes, Cashbox Currencies, Financial Accounts, Currencies, Exchange Rates: العملة، الفرع، النوع، precision، التواريخ، صلاحيات العرض/التعديل |
| تنظيم | Branch, Warehouse: نطاق الفرع، المستودع المركزي، صلاحيات الإسناد |
| أطراف | Party, Address, Supplier Note, Party Role: الحقول حسب الدور، العناوين، الخصوصية، الخطوة التالية |
| تسعير وتكاليف | Price List, Price Rule, Cost: شروط/تواريخ/عملة/دقة، تحذير أثر السعر |
| قوالب الطباعة | Print Template: محرر بصري مستقل، لا يُجبر على EntityEditor البسيط |

## 13. تفاصيل الفلاتر والاختيار والصفحات

### 13.1 معيار الفلتر

لكل عنصر في `filterControls` يجب تسجيل:
- نوعه: بحث نصي، حالة، نوع، parent/branch، currency، date range، lookup متعدد.
- هل يغير query الخادمي فعلاً؟ وهل ينعكس في `activeFilters`؟
- هل يمكن إزالة فلتر واحد؟ وهل Clear All يعيد query والصفحة والترتيب؟
- هل يتعايش مع البحث والفرز؟ وهل يحتفظ بقيمة عند الرجوع من التفاصيل؟
- هل يناسب الهاتف؟ الفلاتر المتقدمة في sheet/panel لا تكدس controls بعرض صغير.

**المخالفة المؤكدة** هي فلتر ظاهر لا يغير نتيجة الاستعلام أو chip لا يمثل حالة فعالة. لا نثبت ذلك من أسماء المتغيرات وحدها؛ يحتاج تتبع Cubit/query واختبار.

### 13.2 تحديد السجلات

- أظهر checkbox الصف فقط إذا كان bulkSelection مفعلاً ويوجد إجراء جماعي حقيقي.
- وضّح selected count، وأبقِ التحديد متسقاً عند تغيير الصفحة/الفلتر. عند تغير مجموعة النتائج امسح التحديد أو اشرح أن التحديد محفوظ.
- «تحديد الصفحة» منفصل عن «تحديد كل النتائج المطابقة». الثاني يحتاج count من الخادم ونطاق query ثابتاً وتأكيداً.
- احمِ كل عملية على مستوى use case/API/RLS، وليس زر الواجهة فقط.
- أظهر نجاح/فشل جزئي مع عدد السجلات المتأثرة؛ لا تعرض نجاحاً عاماً إذا فشل جزء.

### 13.3 حجم الصفحة

المعيار المقترح 25 افتراضياً و10/25/50/100 كخيارات، لكن يجب أولاً فحص قيم `PagedQuery` و`CrudListConfig` الفعلية. لا يوجد دليل في config snippets التي تمت مراجعتها على قيمة page size موحدة لكل القوائم؛ لذلك تسجل حالياً «غير محسوم» حتى فحص محرك pagination والـCubits. لا تغيّرها قبل قياس زمن الاستعلام وحجم الصف.

## 14. سجل ملاحظات قابل للتحويل إلى خطة إصلاح

| ID | الملاحظة | الدليل | التقييم الحالي | الإجراء المطلوب | الأولوية |
|---|---|---|---|---|---|
| UX-001 | لا يوجد بعد تقرير مقارنة runtime لكل الـ37 قائمة على breakpoints | سجل الشاشة + configs | غير محسوم | screenshots/اختبارات 360,600,900,1200 وRTL/LTR والثيمين | P1 |
| UX-002 | بعض configs لا تصرح بـviewModes | ملفات configs المذكورة أعلاه | يحتاج حسم defaults | توثيق القرار صراحة في Brief/config | P2 |
| UX-003 | Banks: active filter builder مع controls فارغة | banks_list_config.dart + bank_stats_bar.dart + bank_list_controls.dart | تم التحقق: بطاقات الحالات هي الفلاتر، وchips تعكس query | لا يلزم تعديل؛ يمنع تكرار فلتر الحالة | P1 |
| UX-004 | Financial accounts لديها مجموعتا stats | financial_accounts_list_config.dart | ازدحام محتمل | فحص العرض ودمج/تبديل مجموعة حسب السياق | P1 |
| UX-005 | Cashboxes تعرض 3 StatItem | cashboxes_list_config.dart | موجود؛ responsiveness غير محسوم | اختبار 2-up ثم بطاقة ثالثة دون ضغط | P2 |
| UX-006 | Cost editor يستخدم AppFormDialog مباشرة | cost_editor_dialog.dart + editors.md | منجز في PR #290 | تم ترحيل lifecycle إلى EntityEditor | P2 |
| UX-007 | لا توجد قاعدة موثقة لحجم الصفحة الموحد | configs + recipe | غير محسوم | تتبع PagedQuery/defaults ثم اعتماد options | P2 |
| UX-008 | بعض القوائم تعطّل bulkSelection | configs | قرار capability وليس عيباً | تحقق أن لا checkbox أو toolbar bulk يظهر | P2 |
| UX-009 | لا يوجد تدقيق شامل لحقول الشرح لكل محرر | editor file inventory | قيد التنفيذ؛ أضيف دعم helperKey إلى AppTextField وشرح لحقول مالية/تشغيلية مختارة | استكمال الجرد لكل كيان ونقطة إطلاق، ثم إضافة الشرح حيث يغيّر فهم الحقل قرار المستخدم | P1 |
| UX-010 | لا يوجد تحقق بصري موثق لـProductLine في كل أماكن الاستعمال | CAT-10 spec | غير مثبت | مراجعة التنفيذ الحالي مقابل profile لكل سياق، وعدم افتراض الجرد منفذ | P1 |

## 15. معايير قبول الجرد قبل بدء خطة الإصلاح

يعتبر الجرد جاهزاً عندما:
- لكل شاشة route مسجل: config الفعلي، capabilities، filters، stats، views، row actions، bulk، editor launcher، parent scope، permissions.
- لكل محرر كيان: field inventory مع نوع الحقل، required، helper text، validation، conditional visibility، duplicate behavior.
- لكل قائمة: page size الافتراضي والخيارات، معنى تحديد الكل، sort contract، loading/empty/error/no-results states.
- لكل شاشة ذات اختلاف responsive: صور/اختبارات موثقة على عرض الهاتف واللوحي والحاسوب وRTL/LTR والثيمين.
- كل حكم «مخالف» مربوط بملف/سطر واختبار أو سلوك قابل لإعادة الإنتاج.
- كل «غير محسوم» له طريقة تحقق محددة ومالك/أولوية قبل تحويله إلى إصلاح.

**الخلاصة:** صار لدينا فحص فعلي لملفات إعدادات القوائم الأساسية وعينات محررات، مع مخالفات/مخاطر محددة. لكنه لا يدّعي إغلاق تدقيق كل حقل وكل breakpoint بعد؛ تبقى هذه بنود تحقق واضحة وليست عيوباً مفترضة.


### 16.5 تقدم UX-009 — دفعة الإرشادات الأولى

أضيف `helperKey` إلى `AppTextField` مع تنسيق Core موحد واختبار ترجمة. أضيفت/وُحّدت إرشادات للحقول التالية:
- Brand: صيغة slug اللاتينية عند الحاجة؛ Color: اختصار اللون وترتيب العرض.
- Product Type: سبب قفل الرمز عند وجود ارتباطات.
- Cashbox: رمز الصندوق ونطاق الفرع.
- Financial Account: مصدر الحساب وربط حساب الأستاذ العام.
- Party: أيام سداد المورد وحد ائتمان الزبون.
- Warehouse: قابلية البيع وتجهيز الطلبات الإلكترونية.

هذا يغلق النواقص المثبتة في هذه العينة فقط؛ لا يعني اكتمال جرد كل محررات الكيانات. حقول Bank وBank Account كانت تملك إرشادات قائمة بالفعل.
