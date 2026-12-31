# أخطاء معروفة (لا تُكرَّر)

سجل لأخطاء حدثت فعلاً في هذا المستودع. **اقرأه قبل بناء أي شاشة أو تعديل مكوّن في Core.** عند اكتشاف خطأ جديد أضف له سطراً هنا (الرمز، العَرَض، السبب، القاعدة، ما يفرضها). الأخطاء التي تفرضها اختبارات آلية مذكورة بملف الاختبار.

| الرمز | العَرَض | السبب الجذري | القاعدة | ما يفرضها |
|---|---|---|---|---|
| P-PRINT-01 | ظهور خط منفرد عند إخفاء حقول البطاقة | التصفية أبقت الفواصل بعد حذف الحقول | نظّف الفواصل الطرفية والمكررة عند التصفية وقارن القالب الأصلي قبل وبعد الطباعة | [print_tab_test](../../test/features/catalog/products/details/print/print_tab_test.dart) |
| P-01 | الجدول وحده يتمرّر، والصفحة ثابتة وبلا حشوة | `ListPageTemplate` كان `Column + Expanded` ولا مكوّن إطار للصفحة؛ `maxContentWidth` غير مستخدم | كل قائمة مسطحة تُبنى بـ `CrudListScreen` الذي يركّب `ListPageTemplate`/`AppPageBody`؛ الصفحة كلها تتمرّر، والحشوة والعرض الأقصى من `AppPageBody`. `AppDataTable` يقبل ارتفاعاً غير محدود | `app_page_body_test.dart`، و`ui_quality_gate_test` (P-10) |
| P-02 | نص حرفي `@label: @value` و`Page @page of @lastPage` | easy_localization يستبدل `{name}` فقط لا `@name` | استخدم AppKey مسجلاً وnamedArgs لمتغيرات النص المطابقة كما في [LOCALIZATION](LOCALIZATION.md) | `key_registry_test.dart` |
| P-03 | اختبارات shell تفشل ("Found 0 AppNavigationBar") | الاختبار يمرّر فروعاً فارغة فتعرض `AccessStatusGate` شاشة "لا فروع" | اختبارات shell تبدأ بفرع افتراضي واحد؛ الفروع الفارغة تُمرَّر عمداً فقط | `test/shell/app_shell_test.dart` |
| P-04 | `find.text('Brands')` يجد عنصرين | عنوان الصفحة والـ breadcrumb بالنص نفسه | استخدم `findsWidgets` أو finder محدداً (نوع/Key) عندما يتكرر النص | مراجعة |
| P-05 | القائمة المنسدلة بعد الاختيار وإعادة الفتح تعرض الخيار المختار فقط | نص الحقل (اسم الخيار) كان يُستعمل كاستعلام بحث | استعلام يساوي التسمية المختارة = بلا فلترة؛ تحديد الكل عند التركيز؛ زر x | `app_searchable_dropdown_test.dart` |
| P-06 | شاشة واحدة بمئات الأسطر تضم القائمة والمحرر والتحقق | غياب حد ملزم للحجم رغم توثيق `widgets/` و`sections/` | حدود الملفات من [AGENTS.md](../../AGENTS.md) والاختبارات؛ يُقسَّم بحسب المسؤولية | `ui_quality_gate_test` و`crud_screens_use_engine_test` |
| P-07 | `SnackBar` مبني يدوياً | تجاوز نظام الرسائل | `MessageViewWidgets.showMessage` فقط | `ui_quality_gate_test` |
| P-08 | `'—'` ثابتة، وتركيب نصوص بالربط (`a.tr + ': ' + b`) | يكسر الترجمة وRTL | مفتاح بمتغيرات؛ الحالة غير المتاحة لها مفتاح | `ui_quality_gate_test` |
| P-09 | أزرار نصية «تعديل/حذف» في الصفوف | `rowActions` استخدم `AppButton` | إجراءات السجل أيقونات عبر `AppRowActions`؛ الثانوية في قائمة «المزيد» | `ui_quality_gate_test` |
| P-10 | حقل البحث يمتد بعرض الصفحة | `FilterBar` وضعه في `Expanded` | للبحث عرض أقصى (`searchFieldWidth`) وفلاتر سطرية | `app_filter_bar_test.dart` |
| P-11 | لا طريقة لمسح نص البحث/الفلتر | غياب x وربط الشريحة بالحقل | كل حقل بحث فيه x؛ وشريحة البحث بمعرّف `FilterBar.searchFilterId` تفرغ الحقل عند إزالتها | `app_filter_bar_test.dart` |
| P-12 | شريحة فلتر نصها غير صحيح | استبدال المتغيرات (P-02) + تمرير تسمية الفلتر الخاطئة | تسمية الشريحة = اسم الحقل، والقيمة = القيمة المعروضة | `app_filter_bar_test.dart` |
| P-13 | رسالة خطأ "طول الاسم" تعرض عنوان الحقل | مفتاح خاطئ في المدقق | كل قاعدة تحقق لها مفتاحها | مراجعة |
| P-14 | تبويب الكتالوج يفتح الماركات مباشرة | قرار D-01 القديم | الكتالوج صفحة مركز `/catalog` تفتح مجالاتها داخل فرع الكتالوج | `route_guards_test.dart` |
| P-15 | كيان `Brand` مكرر في domain | ملف قديم متروك | لا يُترك كيان مكرر؛ يُحذف بعد فحص الاستخدامات | مراجعة |
| P-16 | افتراض bucket غير موجود (`brand-logos`) وتأجيل ميزة طلبها المالك رغم وجود Storage موثق | لم تُقرأ وثائق الباك إند (§7) قبل الحكم | قبل أي ميزة تمس الباك إند: ابحث في `docs/backend/` (جداول، Storage، RPC، صلاحيات) واذكر المصدر؛ لا تخترع أسماء موارد | مراجعة |
| P-17 | نتائج البحث البعيدة تتغير لكن قائمة الخيارات المفتوحة لا تتحدث | `RawAutocomplete` يعيد حساب الخيارات عند تغيّر نص الحقل، لا عند تحديث خيارات الأب وحدها | عند تحديث خيارات `SearchableDropdown` أثناء التركيز، حدّث خيارات اللوحة مع الحفاظ على نص البحث والتركيز | `app_searchable_dropdown_test.dart` |
| P-18 | لا يمكن الفرز إلا بحقلين أو يختفي معيار عند تعديل حقل | maxSorts=2 واقتطاع thenSorts بعد عنصر واحد، مع إعادة الاتجاه إلى تصاعدي | الصفر في maxSorts يعني جميع الحقول؛ احتفظ بكل المعايير حسب الأولوية، عطّل الحقل المستخدم في معيار آخر، وحافظ على اتجاه المعيار عند تغيير الحقل | اختبارات app_filter_bar_test وBrand/ColorListQuery |
| P-19 | معيار `sort_order` يُحقن بين معايير المستخدم أو يتصرف كفرز خفي | خلط إعادة الترتيب اليدوي بفرز القائمة | `sort_order` حقل فرز عادي ظاهر؛ إعادة الترتيب اليدوي، إن وجدت، آلية منفصلة ولا يُحقن معيار خفي | اختبارات فرز الكتالوج |
| P-20 | هيكل تحميل جدول على هاتف أو pane ضيق رغم عرض البطاقات | القالب يفرض table كقيمة افتراضية قبل قياس عرض المحتوى | عند عدم وجود وضع محفوظ، اختر شكل التحميل من عرض المحتوى الفعلي؛ الوضع المحفوظ يظل أولوية | app_data_view_responsive_test وlist_page_template_test |
| P-25 | رفض فاتورة شراء تحتوي خصم بند أو فشل حفظ جزئي للرأس/البنود | Flutter كان يرسل مجاميع العميل عبر REST في طلبات منفصلة، ويمنع خصم السطر احتياطياً رغم أن عقد الترحيل يحسبه مرة واحدة | احفظ الرأس والبنود عبر `save_purchase_invoice_draft` في RPC ذرية؛ أرسل الحقول المدخلة فقط، ودع الخادم يحسب المجاميع؛ لا تحاول تنظيف كتابة جزئية | `purchase_invoice_save_test.dart` و`purchase_invoice_draft_test.dart` |
| P-26 | نص عربي يظهر مربعات عند بدء التطبيق ثم يتحسن | `AppFontFamily` استخدم اسم IBM Plex ذي المسافات رغم تسجيل `IBMPlexSansArabic` و`IBMPlexMono` في `pubspec.yaml` | استخدم اسم `family` المسجَّل حرفياً؛ تحقق من الأصول المضمّنة ومن الويب دون cache أو تنزيل خط بديل للحروف العربية | `test/architecture/font_family_declared_test.dart` و`app_text_styles_test.dart` (مطابقة الأسماء؛ التحقق البصري منفصل) |

| P-27 | قائمة الزبائن/الموردين بلا تبديل حالة في الثلاث نقاط ولا تحديد جماعي، وإضافة بصفحة مختلفة عن التعديل | تجاوز CrudFlowsConfig/CrudBulkConfig وغياب CrudStatusColumnConfig، رغم اعتماد نموذج الماركات | لكل دور يدعم الحالة اربط flows وbulk وstatusColumn وحرر الإضافة والتعديل بنفس EntityEditor dialog؛ احفظ صلاحيات القراءة/الكتابة، ولا تخترع حذفاً | حارس مقترح: اختبار تكامل قائمة الأطراف للقائمة المنبثقة والتحديد الجماعي ووحدة المحرر والقراءة فقط |
| P-28 | حفظ الطرف والدور أو العنوان الافتراضي على مراحل رغم عقد B-75 | الاعتماد على REST منفصل بدلاً من RPC الموثقة؛ أخطاء النقل بعد الالتزام مجهولة النتيجة | استخدم save_party_role وحدها لحفظ الطرف والدور والعناوين، نسخ updated_at الخام، وعدم تكرار الطلب عند نتيجة غير مؤكدة؛ لا حذف تعويضي | party_save_test.dart (RPC واحدة، الدقة، النسخ، خطأ/timeout/فشل القراءة) |
| P-29 | عناوين العميل ضخمة وزر إضافة ممتد وشريط صفحات حتى دون الحاجة؛ تسرب محتمل لحقل قائمة أسعار المورد | لم تُقارن الأقسام الفرعية بشاشة المرجع ولم تُربط الحقول بالدور | استخدم عرضاً مضغوطاً وإضافة أيقونية وتحميل المزيد عند وجود صفحة تالية؛ قائمة الأسعار للزبون فقط في العرض والمحرر والحمولة | حارس مقترح: اختبار عرض عند 360/900 ومورد لا يعرض قائمة الأسعار، وعناوين متعددة الصفحات بلا فقدان |

| P-30 | عند الانتقال من الزبائن للموردين يظهر محرر الزبون أو جدوله، وتفاصيل ذات ID متطابق تخلط الدور | NoTransitionPage بلا state.pageKey، وBlocProvider وCrudListScreen قابلان لإعادة استخدام حالة الدور السابق | اربط pageKey بالمسار، ومفتاح القائمة بالدور، ومفتاح التفاصيل بالدور والمعرف؛ تحقق من نوع الدور قبل العمليات | party_cubit_test.dart (تنقل فعلي بين المسارات بنفس المعرف) |
| P-31 | فلتر طرف مكرر للبحث ولا يحقق الحاجة المحاسبية | لم يراجع الفلتر باحتياج المستخدم وعقد A-76 | فلتر الحالة واتجاه الرصيد من القيم المقروءة لكل عملة، بلا جمع أو بيانات مالية وهمية، حافظ على التصفية قبل الترقيم والعدادات | party_cubit_test.dart (إشارتان، عملتان، غياب صف، وصفحات متعددة) |

| P-32 | رسالة صلاحية واحدة تخفي أسباب رفض تفاصيل فاتورة الشراء | اشتراط purchasing.view وحده وخلط رفض الفرع مع غياب الصف وفشل التحميل | طابق anyOf مع RLS، صنّف صفاً فارغاً كغير موجود أو غير متاح دون كشف وجوده، وميّز رفض الفرع المعروف وفشل التحميل | purchase_invoice_access_test.dart وpurchase_invoice_editor_cubit_test.dart |

| P-33 | اختفاء نتائج تبويب بسبب فلتر تبويب آخر | مشاركة استعلام واحد لجميع التبويبات | استعلام مستقل لكل تبويب، وسم واضح للفلاتر غير المطبقة ومسح صريح، بلا تحميل تبويب غير نشط؛ هيّئ الاختبار بالتبويب الذي سيطبّق الفلتر | sales_units_state_test.dart وsales_units_side_panel_host_test.dart وsales_units_tab_widgets_test.dart |

| P-34 | فشل analyze وتحميل الاختبارات بعد استخدام نوع Core أو مفاتيح من enum مختلف | استيراد ملف part مباشرة، وتصادم State مع dartz، واستنتاج النوع المشترك Object لمفاتيح AppKey | استورد المكتبة المالكة للجزء، قيّد استيراد dartz إلى الأنواع المستخدمة، وصرّح بالنوع AppKey عند دمج مفاتيح enums مختلفة | flutter analyze وCI compilation |
| P-35 | الحارس يرفض سياق قائمة سابقاً صالحاً بعد توحيد مسار الجدول | بقاء سجل الشاشة والاستثناء بعد إزالة AppDataView المباشر أو تسجيل حوار تابع كصفحة مستقلة | حدّث السجل والاستثناء معاً عند زوال الإنشاء المباشر، وأبقِ التسجيل للجدول المشترك المالك. وثّق الحوار التابع الذي لا ينشئ قائمة ضمن صف شاشته المالكة كما في [عكس التحويل](https://github.com/AhmadKabawa/my_accounting_software/pull/399) | screen_registry_test.dart وscreen_standard_test.dart وcrud_screens_use_engine_test.dart |

| P-36 | فشل فتح محرر المتغيرات عند العرض المتوسط/الكبير بسبب عنصر غير نشط | احتفظ منشئ اللوحة بسياق الجدول الذي قد يُزال عند فتح اللوحة | مرّر هوية الصف لا BuildContext إلى محرر الصف؛ اقرأ Tokens والسياق الموروث من منشئ اللوحة الحالي | variants_responsive_test.dart |
| P-37 | اختبار يتوقع الطباعة من تبويب الكمية رغم نقله لتبويب الطباعة | عدم تحديث توقع الاختبار عند تنفيذ ق26 من CAT-09 | الكمية للقراءة فقط، واختبار إجراء الطباعة يثبت ارتباطه بتبويب الطباعة لا الكمية | sales_units_tab_widgets_test.dart |
| P-38 | تعذّر معاينة التكلفة بعملة غير أساسية مع وجود B-77 | لوحة التكلفة ظلت تستخدم معاينة العملة الأساسية | استدعِ B-77 بالعملة المختارة وتحقق من تطابق المتغيرات قبل التنفيذ | [عقد المعاينة](../backend/B77_B78_CONTRACT.md) |

| P-38 | اختبار محرر المتغيرات يفشل عند 800 بكسل | توقع BottomSheet لكل عرض أقل من 1200 رغم دعم اللوحة المثبتة على التابلت | اختبر موضع اللوحة وفق عقد WorkPanel وتحقق من ظهور المحرر وعدم الاستثناءات | variants_responsive_test.dart |
| P-39 | تجاوز وصف بطاقة اللوحة ارتفاع الشبكة عند تغيير الترجمة | عمود داخل خلية ثابتة يعطي الوصف ارتفاعاً غير محدود | اجعل الوصف ثانوياً مرناً مع تسمية دلالية كاملة، واستخدم DashboardTemplate.sections للأقسام ذات الارتفاع المتغير | `dashboard_screen_test.dart` و`workspace_dashboard_test.dart` |
| P-40 | اختفى السطر الخامس عند عرض 1366 وتكبير النص إلى 130٪ في [اختبار البيع](../../test/features/pos/pos_final_visual_evidence_test.dart) | تقييد عرض مبلغ الفاتورة وإضافة عدد الأسطر بجانبه يستهلكان من مساحة السلة | اترك العدد في تبويب السلة واستخدم كثافة Core المدمجة للحقول مع حيز مستقل للإجمالي | [اختبار العرض المكبّر](../../test/features/pos/pos_final_visual_evidence_test.dart) و[الفشل المرصود](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52672358396/job/163006738044) |
| P-41 | فشل فتح النظرة العامة بالنقر المزدوج في [اختبار الشريط](../../test/shell/app_shell_windows_sidebar_test.dart) | أُضيف مسار اختبار البيع قبل المسار الافتراضي لفرع `StatefulShellBranch` فتغيّرت وجهة النظرة العامة | حافظ على مسار الفرع الأول عند إضافة سيناريو جانبي، واختبر دخول البيع والعودة منه | اختبارا الطي المؤقت والنقر المزدوج في الملف نفسه، [الفشل المرصود](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52746857547/job/163253647111) |
| P-42 | [اختبار التصنيف](../../test/features/pos/pos_cashier_dialog_regression_test.dart) وجد اسمين عند الاختيار | يظهر الاسم في الدليل وعنوان النتائج | تحقق من ظهور اسم واحد داخل كل موضع بمفتاحه ومن تغير النتائج | اختبار استقلال التصنيفات، [الفشل المرصود](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52746857547/job/163253646933) |
| P-43 | توقّف تجميع اختبارات الكاشير في [CI](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52814640216) | عارض حقل المحاكاة دالة checkout وأُعيدت قائمة الحسابات من rpc وغاب استيراد mocktail | افصل حالة المحاكاة عن أسماء الدوال الموروثة وأعد الحسابات من rows واختبر الطلب والإيصال والسلة التالية | flutter analyze و[اختبار F4](../../test/features/pos/pos_quick_cash_test.dart) |
| P-44 | تجاوز أفقي عند فتح تفاصيل الدفع من F4 في [CI](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52819596387/job/163501918652) | فرض صف الإجمالي بقاء التسمية والمبلغ في سطر واحد ضمن عمود الفاتورة | اسمح بانتقال المبلغ للسطر التالي وفق عرض البطاقة | حالتا غياب الحساب وتعدده في [اختبار F4](../../test/features/pos/pos_quick_cash_test.dart) |

## مصدر الفلاتر والبحث ومن يقرر

- **من أين تأتي خيارات الفلتر؟** حالة مغلقة في domain (enum أو bool، مثل `BrandStatusFilter`) ← **ثابتة في العميل**. بيانات مرجعية تتغير (فروع، عملات، فئات) ← **من الخادم** عبر lookup use case، لا قائمة ثابتة.
- **لماذا يظهر بحث وفلاتر في كل قائمة؟** لأنه الافتراضي لأي قائمة قابلة للنمو. لا يُحذف إلا بقرار مكتوب في [Screen Design Brief](../ui/screen_capabilities.md)؛ إن لم يملك المحرك خيار الإخفاء سجّل فجوة Core.
- **من يقرر؟** مواصفة الشاشة والـ Brief يسجّلان لكل فلتر: مصدره، سبب وجوده، قيمته الافتراضية، وهل بحث الخادم أم العميل. يعتمدها المالك؛ الوكيل لا يضيف فلتراً خارج المواصفة.

## تعريف الإنجاز للواجهة

1. مفاتيح نصوص بالعربية والإنجليزية بلا متغيرات `@`.
2. التزم بحدود الملفات في [AGENTS.md](../../AGENTS.md)، ولا منطق أعمال داخل Widgets.
3. الصفحة كلها تتمرّر عند 360/600/900/1200، RTL وLTR، فاتح وداكن.
4. إجراءات الصف أيقونات بـ tooltip.
5. كل حقل بحث فيه x؛ القوائم المنسدلة تُظهر كل الخيارات عند إعادة الفتح.
6. الاختبارات تمر محلياً (`dart format .`، `flutter analyze`، `flutter test`) ويُذكر ما لم يُشغَّل.
| P-21 | رسالة نجاح الحذف تتأخر حتى انتهاء إعادة تحميل القائمة، فيظهر فشل التحديث أولاً | نشر Flash النجاح بعد load() بدلاً من تأكيد نجاح mutation | انشر نجاح mutation فور استجابة الخادم الناجحة، ثم أعد تحميل القائمة؛ خطأ التحديث يبقى منفصلاً عن نجاح الحذف | paged_list_cubit_test (flash قبل اكتمال refresh) |
| P-22 | تظهر رسالة فشل جماعي مرتين | runBulk يرسل Flash error والواجهة تفتح BulkResultDialog للنتيجة نفسها | عند وجود فشل يعرض BulkResultDialog فقط؛ Flash للنجاح الكامل فقط | paged_list_bulk_test |
| P-23 | تظهر رسالة «حدث خطأ غير متوقع» بعد نجاح POST/PATCH رغم حفظ الربط | PostgREST مع `Prefer: return=minimal` قد يعيد 201 وجسماً فارغاً كسلسلة فارغة؛ `ApiClient` كان يقبل null/204 فقط | استجابة فارغة أو مسافات تُعامل كاستجابة ناجحة عندما يكون النوع `Unit`، وتبقى خطأ للأنواع التي تتطلب بيانات | `api_client_test.dart` (empty Unit write response) |
| P-24 | اختبار نقرة Sidebar الواحدة يفشل رغم سلامة مسار التفاعل، أو يفحص اللوحة قبل استجابتها | عند تفعيل `onDoubleTap` يؤخر Flutter تأكيد `onTap` حتى تنقضي مهلة التمييز بين النقرتين؛ `pumpAndSettle` لا يقدّم مؤقتات الإيماءات المعلّقة | أبقِ مستجيبي النقر على `InkWell` واحد؛ اختبر النقرة الواحدة بتقديم `kDoubleTapTimeout` ثم `pumpAndSettle`، واختبر النقرتين ضمن المهلة دون انتظارها بينهما | `app_double_sidebar_test.dart` و`app_shell_windows_sidebar_test.dart` |

- CAT-10 CI 51199302047: `variant_rollup_calculator.dart` inferred a nullable fold accumulator from the conditional nullable sum; specify `fold<Decimal>`. In a Flutter StatefulWidget importing dartz, narrow the import to `show Either` (or hide State) to avoid colliding with Flutter State. Module capability comparisons use string IDs, not unbound identifiers. These failures are covered by analyzer/compilation; formatter alone cannot validate them.
- CAT-10 CI: unconditional ValueKey(rowId) on grid tiles caused duplicate sibling keys in existing non-expanding views; preserve the old behavior when expansion is absent. Existing responsive grid test reproduces it. Oversized Markdown is frozen to its baseline; split new specs or extract new contract sections rather than growing legacy documents. Validate against docs_size_test.dart.
- CAT-10 CI 51209753351: replacing a config option must remove the original named argument; explicitly type generic CrudDataSection and row callbacks when feature-gated conditional callbacks defeat inference. Widget tests asserting localized interpolation must call useTranslations(locale) and pass locale to buildTestApp for each direction; otherwise a missing uniformValue translation masks the actual rendered amount.


## إصلاحات مؤكدة من مهمة أساس التطوير

- M-02: كان `pos_expense_remote.dart` يستورد `ExpenseKeys` من العرض لتعيين رسائل رفض الوردية. السبب: خلط قرار الأعمال بتوطين الواجهة. Domain يعرّف سبب Failure typed، وPresentation يربطه بمفتاح الترجمة؛ لا تغيّر عقد الخادم أو النصوص. اختبارات `pos_expense_remote_test.dart` و`expense_submission_test.dart` تحمي دلالة الخطأ، وحارس حدود الطبقات يمنع استيراد Data→Presentation.

## Screen standard regressions

- كشف [CI لـ #392](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52701236508/job/163102255950) تكرار أيقونة المالية في عنصر الجرد النقدي ووجود كاتب سياسة تكلفة الافتتاح خارج ميزة التكاليف. في [بوابة البيع #422](https://github.com/AhmadKabawa/my_accounting_software/pull/422) ظهر التعارض أيضاً بين أيقونة المنتجات ومدخل البوابة، فاستُخدم رمز المسح للبوابة. اختر أيقونة مميزة لكل إدخال تنقل ومرّر عملية التكلفة من مالكها عبر جذر DI. يحمي ذلك `destinations_test.dart` و`product_work_panel_boundaries_test.dart`.

- في [اختبار تخصيص الأسعار](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52701236508/job/163102255790) وُضع حوار الهاتف داخل تمرير خارجي بلا حد للارتفاع، ففشل تخطيط الأزرار الثابتة. شغّل اختبار `assignments_test.dart` من زر الميزة كي يقدّم `showAppFormDialog` قيود العرض والارتفاع الفعلية عبر المقاسات.

- في [CI لـ #392](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52681489009) مُرّر غلاف Widget إلى `AppDetailHeader.actions` الذي يقبل `AppButton` فقط، واستخدمت حوارات عرضية `AppFormDialog` مباشرة. أنشئ زرّاً من النوع المطلوب، واستخدم `AppDetailsPanel` للقراءة و`EntityEditor` للإدخال. يتحقق Analyze من النوع ويغطّي `crud_screens_use_engine_test.dart` تركيب الحوارات.

- Purchase entry passed an arbitrary number of full-width variant/color/size
  inputs to `FormFieldRow`, whose contract is up to four controls. Use an
  unbounded vertical collection for these groups. The purchase-entry dialog
  regression exercises the fifth variant at all supported widths.

- Two field treatments, floating labels and external picker labels, misaligned form boxes. Adopt AppFieldShell and verify box tops and heights.
- Optional display currency led to raw money strings and live conversion of historical postings. Use AppBatchedMoneyText.resolved with the saved snapshot.
- Empty sort handlers artificially satisfied CrudSortConfig. Bind two real sort keys to the query and verify their server order. See the [screen standard](../ui/screen_standard.md).

- A dashboard entry brought CORE_CHANGELOG.md to the exclusive 150-line limit. Keep entries together without extra blank lines and run [docs_size_test](../../test/architecture/docs_size_test.dart) before pushing documentation.
- Purchase status cards received fallback page counts as exact when the repository mapped records and discarded `totalIsExact`. Preserve the transport's count metadata across the mapping. [Regression](../../test/features/purchasing/purchase_invoices_list_cubit_test.dart).
- [Finance CI 53023023248](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/53023023248) failed analysis because a one-argument WidgetBuilder and a two-argument route builder combined with ?? inferred Function. Adapt the injected builder inside GoRoute.builder(context, state). The Flutter analyze step checks this signature.
