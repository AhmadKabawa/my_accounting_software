# تحديث — استخدام القشرة والقوالب (2026-11-18) — دليل Core

[العودة إلى الفهرس](../CORE_USAGE.md)

## تحديث — استخدام القشرة والقوالب (2026-11-18)

- AppMenu: مرّر List<AppMenuEntry> مع AppKey لكل عنصر، واستعمله لقوائم المستخدم وإجراءات الصفوف. تُعرض تسمية العنصر بسطر واحد مع ellipsis إذا ضاق عرض القائمة؛ لا تفترض أن النص الكامل سيبقى ظاهراً في نافذة صغيرة.
- AppBreadcrumb: مرّر قائمة AppBreadcrumbItem؛ آخر عنصر هو موضع الصفحة الحالي. داخل AppShell يمكن تمرير breadcrumbBuilder الذي يستقبل GoRouterState ويعيد القائمة؛ عند غيابه تستعمل القشرة breadcrumbs الثابتة القديمة.
- AppPageHeader: عنوان AppKey، وعدد اختياري، وslot للإجراء الأساسي والفتات.
- FormPageTemplate هو T3 (حد 720) وDashboardTemplate هو T5 (حد AppPageBody). استخدم DetailPageTemplate أو SettingsPageTemplate للتفاصيل والإعدادات الجديدة. الشاشة المالكة تمرر المحتوى والحالة والبطاقات؛ لا تضع الصلاحيات أو منطق الأعمال داخل القالب. AUTH-04 يفلتر DashboardCardDefinition باستخدام AccessCubit وصلاحية البطاقة وسجل allRoutes قبل تمرير البطاقات إلى T5.
- AppShell يقبل beforeBranchChange ليقرر صاحب الشاشة ما إذا كان تغيير الفرع مسموحاً بعد تأكيد C07. لا يعرف Shell شيئاً عن سلة البيع.
- يمرّر AppRouter زر عملة العرض إلى `AppShellTopBar.displayCurrencyAction`. يبدّل الزر ترتيب العملتين في عرض الجلسة الحالية. اختيار الفرع يعيد عرض التفضيلات المحفوظة له. تُحفظ التفضيلات من صفحة الإعدادات.
- على Windows يمرر AppRouter قدرة supportsCollapsibleSidebar من PlatformCapabilities وAppSettingsManager؛ لا يستعمل الويب هذه القدرة، ويبقى Sidebar موسعاً. زر الرجوع الداخلي يستخدم go_router.
- `UnsavedChangesGuard` يمرر من AppRouter إلى AppShell. FormPageTemplate يسجل نفسه تلقائياً عندما `dirty=true` أو `saving=true` داخل نطاق القشرة، ويستعمل ConfirmDialog نفسه لحارس PopScope ولتغيير الفرع/الوجهة.
- علّم عنصر قائمة المستخدم الذي يجب أن يطلب تأكيد التغييرات بـ `requiresUnsavedChangesCheck: true` (يُستخدم لتسجيل الخروج). يمكن للمالك تمرير `beforeDestinationChange` لتقرير السماح بتغيير الوجهة قبل سؤال الحارس.
- الحراسة تغطي التنقلات التي تمر عبر AppShell فقط. `context.go` البرمجي، وزر الرجوع في المتصفح، وتغيير الرابط يدوياً غير مغطاة في هذه الآلية.


## استخدام AUTH-04 — 2026-11-20

- استخدم `DashboardTemplate` (T5) مع `AppEmptyState` عند عدم وجود بطاقة مسموحة ذات `RouteItem` مسجل في `allRoutes`.
- الشاشة تملك فلترة الصلاحيات والتحقق من تسجيل الوجهة؛ القالب لا يعرف AccessCubit أو GoRouter أو الأدوار.
- بطاقة الوجهة تستخدم `AppCard` و`AppIcon` و`AppText`، وتعلن دلالة زر واحدة مع اسم مترجم، وهدف لمس لا يقل عن token `AppComponentSize.hitArea`، وتفعيل InkWell بلوحة المفاتيح.
- لا تضف تعريف بطاقة حتى تكون الشاشة المستهدفة مبنية ومسجلة في GoRouter.

## متابعة الاستخدام — 2026-11-19

- AppShell يستقبل الآن AppMenuEntry من AppRouter؛ العناصر الافتراضية تتيح الملف الشخصي وتسجيل الخروج.
- قائمة الجوال تعرض أول أربع وجهات ثم «المزيد» عند وجود أكثر من خمس وجهات؛ اختيار وجهة إضافية ينقل إلى فرع GoRouter الصحيح.
- ScopeSelector يعرض فقط الفروع التي تسمح canView بها، ويحدد viewOnly بحسب canOperate.
- FormPageTemplate وDashboardTemplate يعرضان EmptyState افتراضياً عند غياب البيانات، ويمكن للشاشة تمرير EmptyState مخصص.


## تحديث الاستخدام — AppBadge وحارس التنقل (2026-11-19)

مثال الشارة: AppBadge(label: BadgeKeys.posted, tone: AppBadgeTone.success, size: AppBadgeSize.small).
مثال حالة: DocStatusBadge(status: 'PARTIAL').
- استخدم AppBadge مع AppKey إلزامي؛ النغمة لا تحمل المعنى وحدها. DocStatusBadge يترجم حالات المستند والسداد المعروفة، ويعرض BadgeKeys.unknown بنغمة محايدة للحالة غير المعروفة.
- DocStatusBadge يستعمل AppBadge؛ C12 ScopeSelector يستعمل AppBadge لوسم view-only، وC46 AppShell يستعمل C12 في شريطه العلوي.
- التنقل إلى فرع غير نشط لا يستدعي الحارس. إعادة اختيار الفرع النشط، وتسجيل الخروج، وتغيير فرع المؤسسة تستدعيه. رفض beforeDestinationChange يوقف التنقل مباشرة؛ رفض beforeBranchChange من المالك يسبق الحارس. لا يُستدعى discard إلا بعد اكتمال الانتقال.
- إزالة leading الخاص بالقشرة تعني أن الصفحة/المسار مسؤول عن الرجوع؛ لا تستخدم context.pop() من AppShell لتجاوز PopScope.


## أمثلة استخدام Catalog UI — 2026-11-19

> أمثلة SearchableDropdown القديمة للتوافق فقط؛ لا تبنِ بها منتقي كيان جديد. انظر [مسار EntityPicker](../../ui/entity_picker.md).

- `SearchableDropdown<String>(options: options, labelKey: CatalogUiKeys.chooseOption, optionLabel: (x) => x, value: selected, onChanged: onSelected)`؛ للبحث البعيد مرّر `filterLocally: false` و`onQueryChanged`، وحدّث `options` من مالك الحالة. استبدل قائمة الخيارات بقائمة immutable جديدة عند وصول النتيجة حتى تتحدث نتائج الويب والورقة السفلية.
- `FilterBar(onSearchChanged: cubit.search, activeFilters: chips, onClearAll: cubit.clearFilters, filterPanelBuilder: (context, apply) => FilterEditor(onApply: apply))`؛ الشاشة تملك قيم الفلاتر والاستعلام.
- `AppRowActions(primary: [AppRowAction(icon: AppIcons.edit, labelKey: ..., onPressed: ...)], overflow: [...])` داخل `rowActionsBuilder`؛ أيقونات بتلميح، حتى إجراءين ظاهرين، والباقي في «المزيد». الإجراء المدمّر `destructive: true`. ممنوع `AppButton` في الصفوف (يفرضه `ui_quality_gate_test`).
- `FilterBar`: يحدّ عرض البحث ويضيف زر x؛ مرّر `filterControls` ليظهر الفلتر سطرياً (والهاتف ورقة سفلية)، وأعطِ شريحة البحث `id: FilterBar.searchFilterId` ليُفرَّغ الحقل عند إزالتها أو «مسح الكل». إن كان للمالك مؤقّت debounce فمرّر `debounce: Duration.zero` كي لا يتأخر البحث مرتين.
- `AppDataTable<Row>(columns: columns, rows: currentServerPage, rowId: (row) => row.id, onSort: cubit.sort, onPageChanged: cubit.goToPage, onPageSizeChanged: cubit.setPageSize)`؛ بطاقات الهاتف تستخدم AppCard، ويمكن تمرير `cardBuilder` للتخصيص.؛ على الهاتف مرّر `hasMore` و`onLoadMore`. لا تمرر كامل المجموعة ثم تطلب من الجدول فرزها محلياً.
- القوائم التقليدية تستخدم `CrudListScreen(config: ...)` وليس `ListPageTemplate` مباشرةً. يمر المحرك عبر AppPageBody: حشوة `AppSpacing.md`، حد عرض `ScreenEngine.maxContentWidth` وتمرير صفحة واحد. لا تكرر الحشوة أو التمرير. راجع [وصفة CRUD](../../ui/new_crud_feature_recipe.md).


## تحديث استخدام مكونات Catalog UI — مراجعة الجودة

- AppTextField يقبل onChanged للبحث، وfocusNode عند دمجه مع RawAutocomplete، وautofocus لحقل البحث داخل BottomSheet. يظل controller مملوكاً للصفحة/المكوّن الذي أنشأه.
- AppBadge يقبل labelArgs لمتغيرات AppKey، وonRemove مع removeLabel لإظهار شارة قابلة للإزالة. استخدم AppKey ذات placeholders متطابقة في ar/en.
- AppDataTable على الهاتف يعرض زر «ترتيب حسب» عندما يوجد onSort وأعمدة قابلة للفرز؛ اختيار العمود يرسل DataTableSort إلى المالك ولا ينفذ فرزاً محلياً.
- `ListPageTemplate` يرسم الخطأ وRetry عند `state=error` و`errorKey`، ويحتفظ ببيانات قديمة عند `refreshErrorKey`. يربط CrudListScreen هذه الحالات تلقائياً؛ لا تكرر بانر الخطأ.

## تحديث استخدام Catalog UI — إصلاحات المراجعة 2026-11-19

- AppTextField يقبل `readOnly` و`onTap`. القراءة فقط تحتفظ بمظهر الحقل الفعّال، بخلاف `enabled: false` الذي يظهر رمادياً؛ استعملهما للحقل الذي يعرض قيمة ولا يُحرَّر نصاً (مثل زر فتح ورقة الاختيار).
- SearchableDropdown على سطح المكتب: النص المكتوب بحث فقط؛ عند فقدان التركيز يعود الحقل إلى نص القيمة المختارة (أو فارغاً)، ويُرسَل `onQueryChanged('')` لتحرير الاستعلام. زر المسح يستدعي `onChanged(null)` ويظهر افتراضياً (`clearable: true`)؛ مرّر `clearable: false` لحقل يجب أن يحمل قيمة دائماً (مثل عدد الصفوف في الجدول).
- حالات التحميل والخطأ و«لا نتائج» تظهر تحت الحقل لا داخل اللوحة (RawAutocomplete لا يعرض لوحة بلا خيارات)، ويظهر `onAddNew` في الحالة نفسها عند عدم وجود نتائج.
- على الهاتف يُعلن SearchableDropdown كزر واحد (التسمية + القيمة الحالية) بمظهر فعّال؛ حقل البحث وحقل FilterBar يعرضان زر «بحث» على لوحة المفاتيح، والإرسال يبحث فوراً دون انتظار debounce.
- AppBadge القابل للإزالة: مساحة لمس زر الإزالة لا تقل عن `AppComponentSize.hitArea` على الهاتف (تكبر الشارة هناك)، والنص يُقرأ مرة واحدة من تسمية الحاوية.

## AUTH-01: الدخول باسم المستخدم (قرار-66)

- `resolveLoginEmail` (domain) يحوّل اسم المستخدم إلى `username@<LOGIN_EMAIL_DOMAIN>` بأحرف صغيرة؛ وما فيه `@` يُرسَل كما كُتب. التحويل داخل `LoginUseCase` وحده، والنطاق يُحقن من `AppConfig.loginEmailDomain`.
- `AuthFlowCubit.signIn(identifier:, password:)` (بدل `signInWithEmail`). رفض الدخول يصل الصفحة كـ `SignInFailedEffect` فتعرضه في `InlineBanner` واحد (C38) فوق الحقول، ولا يُرسَل flash مكرر. بقية أخطاء المسارات الأخرى كما كانت.
- `AuthPageScaffold(header:)` لكتلة العلامة فوق العنوان؛ شعار v1 نص `vaude` بلا أصل صورة.
- مع `forgotPasswordEnabled = false` يظهر نص «تواصل مع مدير النظام» بدل رابط الاستعادة.

## AUTH-03: اختيار الفرع (قرار-67)

- المسار `AuthRoutes.selectBranch` (`/select-branch`) محمي. القاعدة في `resolveRedirect(branchSelectionRequired: ...)`، والمدخل من `AccessState.needsBranchSelection` (جاهز + لا فرع محدد + أكثر من فرع قابل للعرض). فرع واحد يُختار تلقائياً في `AccessCubit` فلا تظهر الشاشة.
- الشاشة `SelectBranchScreen` تعرض الفروع القابلة للعرض فقط، وشارة «عرض فقط» حيث `canOperate=false`، ثم `AccessCubit.selectBranch`. الخروج من الشاشة يتم بقاعدة التوجيه لا بتنقل يدوي.
- الاختبارات كُتبت ولم تُشغَّل (لا SDK في بيئة الكتابة): `route_guards_test`, `access_cubit_test`, `select_branch_screen_test`.

## AppValidator: pattern وhttpUrl

- `ValidationRule.pattern` مع `params: {ValidationRule.pattern: RegExp(...)}` (يجب أن يطابق النص كله).
- `ValidationRule.httpUrl`: رابط مطلق http/https له host.
- رسائل الميزة تُمرَّر بـ `customKeys` (مثال: `features/catalog/.../brand_field_validators.dart`). لا تكتب مدققاً موازياً.

## الشريط الجانبي: عناصر فرعية

`NavBarItem.icons(..., children: [NavBarChild(label:, icon:, path:, group:)])` في `shell/destinations.dart`. `group` (AppKey) هو العنوان الذي يُدرج الصفحة تحته؛ ينظّم فقط ولا يخفي شيئاً (`NavBarItem.groups`). تظهر الأبناء في `AppDoubleSidebar` (التابلت والمكتب: عمود وحدات + لوحة صفحات بعناوين قابلة للطي) وفي `AppSidebar` (درج الهاتف: شجرة، وصفها الأول «نظرة عامة» يفتح صفحة الأب). يمرَّر `activePath` و`onChildSelected` من الشل ويستخدم `context.go(path)`. لا يتأثر شريط الهاتف السفلي. المسار الفرعي يجب أن يكون داخل فرع العنصر نفسه. قواعد الضغط في `docs/ui/sidebar_behavior.md`، والميزات المؤجلة في `docs/ui/sidebar_future_features.md`.
