# تعليمات العمل لمشروع VAUDE ERP

هذه القواعد ملزمة لكل أداة AI (Claude Code وCodex وCursor وغيرها). المشروع Flutter/Dart Feature-first + GetIt + Cubit/Bloc + Dio + Supabase.

## Preflight

القراءة الإلزامية لأي شاشة — بالترتيب، دون فتح مراجع أخرى مسبقاً:
1. AGENTS.md (هذا الملف).
2. [شجرة نوع الشاشة](docs/ui/screen_type_decision.md) لتصنيف المسار والأجزاء المستقلة.
3. وصفة النوع المحدد في الشجرة فقط.

قبل كتابة Dart اكتب **Screen Design Brief** في وصف التغيير: المسار والنوع، الحقول والعقد الفعلي للبيانات، الصلاحيات، كل خاصية في الوصفة نعم/لا مع سبب، Core APIs المستخدمة، حالات التحميل/الخطأ/الفراغ والإجراءات، الاستثناء المعتمد (إن وجد). حدّثه عند تغير القرار ولا تنفذ خصائص بلا حاجة.

### اقرأ عند الحاجة

| المحفز في Brief أو نطاق المهمة | الوثيقة |
|---|---|
| تنفيذ أو إعادة تصميم أو ترحيل شاشة | [build-screen](.agents/skills/build-screen/SKILL.md) |
| التحقق بحسب القدرات (البيئة وCI واللقطات) | [التحقق بحسب القدرات](docs/ui/verification_by_capability.md) |
| قائمة تحتاج إعداداً متقدماً | [إعداد المحرك](docs/ui/recipes/crud_engine_configuration.md) |
| قائمة تحتاج حقول صور | [صور CRUD](docs/ui/recipes/crud_image_fields.md) |
| محرر إضافة/تعديل كيان | [editors](docs/ui/editors.md) |
| تكرار/نسخ سجل | [duplicate_rules](docs/ui/duplicate_rules.md) |
| منتقي/إضافة سريعة لكيان | [entity_picker](docs/ui/entity_picker.md) |
| عقد إضافة سريعة مباشر خارج المنتقي | [QUICK_CREATE_CONTRACT](docs/architecture/QUICK_CREATE_CONTRACT.md) |
| نموذج أو أزرار أو تخطيط أو تفاصيل أو إعدادات تحتاج قراراً بصرياً | [layout_rules](docs/ui/layout_rules.md) |
| مسار متداخل أو تعدد عروض أو بطاقات ملخص أو نسخ | [screen_study_rules](docs/ui/screen_study_rules.md) |
| خصائص عرض إضافية لم تُحسم في الوصفة | [screen_capabilities](docs/ui/screen_capabilities.md) |
| إعداد Brief معقد أو رحلة متعددة الشاشات | [SCREEN_BUILD_PLAYBOOK](docs/design/SCREEN_BUILD_PLAYBOOK.md) |
| تغيير حدود الطبقات / DI / إضافة Core جديد | [ARCHITECTURE_RULES](docs/architecture/ARCHITECTURE_RULES.md) |
| اكتشاف Core API موجود | [CORE_MAP](docs/architecture/CORE_MAP.md) |
| مثال استخدام API مختار لم يكفِ مصدره | [CORE_USAGE](docs/architecture/CORE_USAGE.md) |
| خلل سبق حدوثه أو فشل حارس | [KNOWN_PITFALLS](docs/architecture/KNOWN_PITFALLS.md) |
| فجوة أو إهمال Core | [core_gaps](docs/ui/core_gaps.md) |
| إضافة أو تغيير مفاتيح/متغيرات ترجمة | [LOCALIZATION](docs/architecture/LOCALIZATION.md) |
| تحديد حارس مطلوب أو استثناء | [enforcement](docs/ui/enforcement.md) |
| ميزة جديدة تحتاج ملفات/DI/اختبارات | [FEATURE_TEMPLATE](docs/architecture/FEATURE_TEMPLATE.md) |
| مراجعة اكتمال ميزة كاملة | [FEATURE_CHECKLIST](docs/architecture/FEATURE_CHECKLIST.md) |
| سلوك شاشة محددة غير محسوم | [مواصفات التصميم](docs/design/specs/) |
| عقد API أو قاعدة بيانات | [backend](docs/backend/) |
| اختبار Core موجود أو فجوة تغطية | [CORE_TEST_COVERAGE](docs/architecture/CORE_TEST_COVERAGE.md) |
| سؤال معايير كتابة Dart | [CODING_STANDARDS](docs/architecture/CODING_STANDARDS.md) |

لا تقرأ أي وثيقة لا يطابقها محفز في Brief أو نطاق المهمة؛ **لا تقرأ [docs/archive](docs/archive/) إلا بطلب صريح**. اقرأ كود Core للمكونات التي ستستخدمها فعلاً (التوقيع والمستهلكون والاختبارات)، ولا تبنِ بديلاً موازياً. استخدم [فهرس الوثائق](docs/README.md) للاكتشاف فقط.

## مهارات المشروع

المصدر الوحيد لمحتوى مهارات المشروع هو `.agents/skills/<skill-name>/SKILL.md` لجميع الوكلاء. اقرأ المهارة المطابقة مباشرة عند بدء مرحلتها، ولا تنشئ نسخًا مستقلة أو تعتمد محتوى `.claude/skills`؛ هذه المسارات توافقية فقط وتشير إلى المصدر الموحد.

- [build-screen](.agents/skills/build-screen/SKILL.md) ينسّق تنفيذ شاشة أو إعادة تصميمها أو ترحيلها.
- [screen-spec](.agents/skills/screen-spec/SKILL.md) يضع مواصفة الشاشة عندما يتطلب النطاق دراسة تجربة المستخدم.
- [screen-ux-review](.agents/skills/screen-ux-review/SKILL.md) يراجع سهولة الاستخدام والتسلسل والمشاكل وفق دليل واضح قبل/بعد التنفيذ.
- [screen-layout-architect](.agents/skills/screen-layout-architect/SKILL.md) يخطط تقسيم الشاشة وعرضها وتجميع المكونات واستجابتها قبل كتابة الكود.
- [screen-data-contract](.agents/skills/screen-data-contract/SKILL.md) يتحقق من عقد القراءة والاستعلام والصلاحيات والكتابة قبل بناء الشاشة.
- [screen-builder](.agents/skills/screen-builder/SKILL.md) ينفّذ الشاشة وفق الـBrief والمواصفة عند انطباقها.
- [ui-ux-pro-max](.agents/skills/ui-ux-pro-max/SKILL.md) يوفّر مراجع استشارية لخيارات Flutter وسهولة الاستخدام في Preflight.
- [ui-review](.agents/skills/ui-review/SKILL.md) يراجع عرض الشاشة المنفّذة وتفاعلها.
- [new-feature](.agents/skills/new-feature/SKILL.md) يوجّه تأسيس ميزة بطبقاتها واعتمادياتها واختباراتها.
- [core-usage](.agents/skills/core-usage/SKILL.md) يحدّد قدرة Core القائمة ويتحقق من عقد استخدامها.
- [core-change](.agents/skills/core-change/SKILL.md) يوجّه تغيير واجهة أو سلوك أو عقد مشترك.
- [pre-pr-review](.agents/skills/pre-pr-review/SKILL.md) يراجع فرق التغيير قبل الـPR بالقراءة فقط.
- [learn-from-mistake](.agents/skills/learn-from-mistake/SKILL.md) يحلّل خطأً مؤكدًا ويقترح منع تكراره.
- [flutter-fix-layout-issues](.agents/skills/flutter-fix-layout-issues/SKILL.md) يُستدعى من build-screen لتشخيص overflow أو خطأ قيود مؤكد.

## عند تعارض مصدرين
الترتيب الحاكم: الاختبارات الحارسة أولاً، ثم AGENTS.md، ثم وثائق docs/ui، ثم مهارات المشروع، ثم المهارات الخارجية. أبلغ عن التعارض في وصف التغيير ولا تختر عشوائياً؛ الكود وعقد البيانات يحددان الإمكانات الفعلية.

## قواعد قاطعة (راجع [enforcement](docs/ui/enforcement.md))

- طبّق [معيار الشاشات الإلزامي](docs/ui/screen_standard.md) للقوائم والتفاصيل وحوارات العمليات.
  الاستثناء بموافقة المالك ويُسجّل في سجل الاستثناءات؛ اتبع عقد الافتراضيات المرتبط بالمعيار.
- حدود الأسطر من [ثوابت الاختبارات](test/architecture/architecture_limits.dart): presentation ≤300 سطر (pages/widgets/sections/dialogs)، list config ≤250 سطر (*_list_config.dart). الوثائق الإرشادية الجديدة/المعدلة <150 سطر؛ AGENTS <120 سطر. قسّم بحسب المسؤولية ولا تغيّر المسار للتحايل. المواصفات التاريخية الطويلة القائمة لا تُختصر لمجرد نقلها.
- الترجمة: enum implements AppKey في feature/presentation/localization أو core/localization/keys؛ اشتق `<section>.<name>` وسجّل ...XKeys.values في [key_registry.dart](lib/app/localization/key_registry.dart). مثال BrandsKeys.brandName مع ar/en؛ متغيرات القيم المتطابقة مثل {count} تُمرر بـ namedArgs؛ لا مفتاح مكرر/غير مسجّل أو نص فارغ أو @name. [اختبار السجل](test/localization/key_registry_test.dart).
- لا أبعاد/تباعد/ألوان/مدد واجهة ثابتة خارج توكنز Core (حتى widgets المشتركة تستخدمها)؛ صح: context.ui.spacing.md وAppComponentSize وcontext.ui.theme.colors؛ خطأ: SizedBox(width: 12)، Colors.red، Duration ثابتة لتأثير واجهة. المصادر: [app_enums](lib/app/core/presentation/design_system/responsive/engine/app_enums/)، [app_colors.dart](lib/app/core/presentation/design_system/theme/app_colors.dart)، [app_motion.dart](lib/app/core/presentation/design_system/tokens/app_motion.dart). القاعدة أوسع من regex الاختبار؛ لا تخلط أرقام الأعمال مع التوكنز.
- tr: مرّر AppKey مباشرة عند قبول المكوّن له (صح: AppText(BrandsKeys.title)، AppButton(CommonKeys.save, onPressed: save))؛ عند حاجة String استخدم .tr(context: context) أو CatalogUiKeys.resultsCount.tr(context: context, namedArgs: {'count': count.toString()}) (من filter_bar_layout.part.dart؛ خطأ: 'brands.title'.tr() أو AppText.raw('Save') أو تركيب جملة مترجمة بالجمع).
- كل قائمة CRUD تقليدية تمر بـ CrudListScreen + CrudListConfig؛ AppDataView وحده ليس محركاً. سجّل الشاشة في [screen registry](docs/ui/screen_registry.md)؛ الاستثناء فقط وفق [الشجرة](docs/ui/screen_type_decision.md) و[سجل الاستثناءات](docs/ui/screen_exceptions.md).
- محرر كيان أساسي عبر EntityEditor أو محوّل CrudEditorDialog/نقطة التحرير المشتركة؛ لا تبنِ lifecycle مستقلاً أو تحايل تخطيطياً عند نقص Core؛ اتبع [editors](docs/ui/editors.md).
- أي إضافة/تعديل/إزالة/إهمال في Core: سجّل [CORE_CHANGELOG](docs/core/CORE_CHANGELOG.md) وحدّث الوثيقة المعنية في التغيير نفسه؛ وإلا فالتغيير غير مكتمل.

## Deprecated / بديل (لا تستخدم القديم في عمل جديد)

| قديم/محظور | البديل |
|---|---|
| AppLookupPicker, LookupMultiPicker, LookupSinglePicker, LookupFilterBar, CategorySelectionPicker (أزيلت) | LookupPickerField / LookupSinglePickerField للمنتج؛ CoreEntityPickerField.fromSource خارج الكتالوج |
| AppQuickCreateDialog (LEGACY قائم) | AppQuickCreateLauncher → محرر الكيان نفسه عبر QuickCreateLauncher |
| SearchableDropdown لاختيار كيان جديد | CoreEntityPickerField أو قالب المنتج؛ لا تستبدل فلاتر قائمة ثابتة بلا سبب |
| ListPageTemplate (وسم @Deprecated للـslots): filterBar/activeFilters/viewModeSwitcher؛ actions؛ primaryAction | toolbar (ListToolbarConfig)؛ stats؛ addAction؛ استعمل CrudListConfig في صفحات CRUD |
| AppFormDialog.onReset (deprecated) | onRestoreOriginal |
| CrudFlowsConfig.hideDeleteWhenCannotDelete (deprecated) | canDelete + سبب منع محلي؛ الزر ظاهر ومعطل |
| SnackBar/ScaffoldMessenger، TextButton/ElevatedButton/IconButton/TextFormField خام | MessageViewWidgets، AppButton/AppIconButton/AppTextField |
| أزرار الصف النصية | AppRowActions + AppRowAction |
| زر حفظ صفحة ممتد على الحاسوب أو Row من أزرار Expanded دون حاجة | FormActionBar في FormPageTemplate؛ AppButtonGroup لبقية الإجراءات |

تم وسم slots القديمة في ListPageTemplate مع الإبقاء على التوافق. لا تُعِد APIs المحذوفة، ولا تُهمل SearchableDropdown أو ListPageTemplate نفسه ما دام لهما استخدام مشروع. راجع [فجوات Core](docs/ui/core_gaps.md) قبل أي deprecation إضافي.

## العمل الآمن والمعمارية

- احفظ Feature-first وحدود data/domain/presentation؛ لا تستورد ميزات أخرى إلا بالعقود والمسارات المعتمدة. لا تكرر Dio أو GetIt أو Failure/ExceptionMapper؛ سجّل DI في composition root فقط.
- اكتب أقل كود صحيح وآمن؛ لا packages/abstractions أو TODO أو بيانات وهمية بلا حاجة. افحص الاستخدام والمصدر قبل إنشاء/حذف Core؛ لا تضع منطق أعمال/حسابات داخل Widgets.
- استخدم Cubit افتراضياً، sealed + Equatable؛ Bloc عند الحاجة للتزامن ([ADR-0002](docs/architecture/ADR/0002-state-modeling-and-bloc-vs-cubit.md)). State للبيانات وEffects للأحداث؛ GoRouter للتنقل؛ أغلق Controllers/Cubits، ألغِ الطلبات، افحص mounted بعد await.
- استخدم Money وAmountFormatter وMoneyRounding كما في [ADR-0005](docs/architecture/ADR/0005-money-type-and-amount-formatter.md)، لا double للحساب المالي. لا تخترع قواعد مالية أو مخزون أو ترحيل؛ تحقق من عقود ERP واطلب حسم الغموض المؤثر.
- Supabase عبر Dio المشترك؛ لا service_role أو أسرار أو print أو تسجيل بيانات حساسة؛ RLS والتحقق الخادمي، الصلاحية بالفرع من AccessSnapshot، لا يكفي إخفاء الزر. اتبع قواعد Retry/idempotency وTokens.
- v1 متصل؛ لا تفترض جاهزية المزامنة المحلية/outbox في v2؛ اتبع [OPEN_DECISIONS](docs/OPEN_DECISIONS.md) ونطاق المرحلة.
- Web أولاً؛ اعزل API المنصة وdart:io ([PLATFORM_STRATEGY](docs/architecture/PLATFORM_STRATEGY.md))؛ راعِ CORS/HTTPS وRTL/LTR والثيم والاستجابة. لا تدّعِ تحقق منصة لم تُختبر.
- اختبر السلوك المعدّل والحالات الحدية والفشل والإلغاء؛ اعزل الشبكة، نسّق Dart المعدّل، واذكر ما لم يُختبر. في مهمة توثيق لا تعدّل كود التطبيق؛ حدّث الحراس المرتبطين بالتوجيه فقط عند الحاجة.
- اعمل بفرع مستقل ولا تدمج تلقائياً إلا بطلب صريح. راجع diff ونطاق التغييرات والأمان؛ لخّص النتائج والقيود. راجع المعايير أو فهرس المعمارية عند مطابقة المحفز. عند العمل على `fix/development-foundation-audit` ابدأ بـ[خطة المهمة وسجل الحالة](docs/audits/DEVELOPMENT_FOUNDATION_PLAN.md).

## قبل التسليم

- [ ] راجع حدود الأسطر والتقسيم حسب المسؤولية: [الثوابت](test/architecture/architecture_limits.dart).
- [ ] مفاتيح AppKey في السجل وar/en: [حارس الترجمة](test/localization/key_registry_test.dart).
- [ ] أبعاد وألوان وتباعد ومدد من Core: [الحارس](test/architecture/no_magic_numbers_test.dart).
- [ ] tr مطابق للقاعدة أعلاه؛ راجع [LOCALIZATION](docs/architecture/LOCALIZATION.md) عند استخدام namedArgs.
- [ ] إن تغيّر Core فحدّث [CORE_CHANGELOG](docs/core/CORE_CHANGELOG.md) والعقد المتأثر.
- [ ] Brief مكتوب ومحدث، والشاشة مسجلة: [screen registry](docs/ui/screen_registry.md).
- [ ] نسّق Dart المعدّل وشغّل [CI](.github/workflows/flutter-ci.yml) والحراس؛ اذكر النتيجة الفعلية وما لم يُختبر.
